/*
만들어야 할거
- 블루투스 연결
- 파서
  - orientation 받아오기
  - 어짜피 float으로 할거라 필요없을듯.
*/

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';



class BLE {
  BluetoothDevice? _device;

  final Map<String, BluetoothDevice> _scannedDevices = {};
  final Map<String, BluetoothCharacteristic> _characteristics = {};
  final Map<String, StreamSubscription<List<int>>> _subscriptions = {};

  BluetoothDevice? get connectedDevice => _device;

  bool get isConnected => _device?.isConnected ?? false;

  String _key(String serviceUuid, String characteristicUuid) {
    return '${Guid(serviceUuid)}:${Guid(characteristicUuid)}';
  }

  // 1. 주변 BLE 장치 검색
  Future<List<ScanResult>> scan({
    Duration timeout = const Duration(seconds: 5),
  }) async {
    if (!await FlutterBluePlus.isSupported) {
      throw StateError('BLE is not supported');
    }

    await FlutterBluePlus.adapterState
        .where((state) => state == BluetoothAdapterState.on)
        .first
        .timeout(const Duration(seconds: 10));

    _scannedDevices.clear();
    final results = <String, ScanResult>{};

    final subscription = FlutterBluePlus.onScanResults.listen((items) {
      for (final result in items) {
        final id = result.device.remoteId.toString();
        results[id] = result;
        _scannedDevices[id] = result.device;
      }
    });

    try {
      await FlutterBluePlus.startScan(timeout: timeout);

      if (FlutterBluePlus.isScanningNow) {
        await FlutterBluePlus.isScanning
            .where((scanning) => !scanning)
            .first;
      }
    } finally {
      await subscription.cancel();
    }

    return results.values.toList();
  }

  // 2. 검색된 장치의 이름으로 연결
  Future<void> connect(String deviceName) async {
    if (isConnected) {
      throw StateError('Already connected');
    }

    BluetoothDevice? target;

    for (final device in _scannedDevices.values) {
      if (device.advName == deviceName ||
          device.platformName == deviceName) {
        target = device;
        break;
      }
    }

    if (target == null) {
      throw StateError('Device not found: $deviceName');
    }

    await target.connect(license: License.nonprofit);
    _device = target;

    // 재연결 시 서비스와 Characteristic을 다시 검색해야 함
    _characteristics.clear();
  }

  // 내부 함수: UUID로 Characteristic 찾기
  Future<BluetoothCharacteristic> _getCharacteristic(
    String serviceUuid,
    String characteristicUuid,
  ) async {
    final device = _device;

    if (device == null || !device.isConnected) {
      throw StateError('BLE device is not connected');
    }

    final key = _key(serviceUuid, characteristicUuid);

    if (_characteristics.containsKey(key)) {
      return _characteristics[key]!;
    }

    final services = await device.discoverServices();

    for (final service in services) {
      if (service.uuid != Guid(serviceUuid)) continue;

      for (final characteristic in service.characteristics) {
        if (characteristic.uuid == Guid(characteristicUuid)) {
          _characteristics[key] = characteristic;
          return characteristic;
        }
      }
    }

    throw StateError('Characteristic not found: $key');
  }

  // 3. Notify 구독
  Future<Stream<List<int>>> subscribe(
    String serviceUuid,
    String characteristicUuid,
  ) async {
    final characteristic = await _getCharacteristic(
      serviceUuid,
      characteristicUuid,
    );

    if (!characteristic.properties.notify &&
        !characteristic.properties.indicate) {
      throw StateError('Characteristic does not support notify');
    }

    // 중복 구독을 피하기 위해 기존 구독 해제
    final key = _key(serviceUuid, characteristicUuid);
    await _subscriptions[key]?.cancel();
    _subscriptions.remove(key);

    final controller = StreamController<List<int>>.broadcast();

    final subscription = characteristic.onValueReceived.listen(
      (value) {
        if (!controller.isClosed) {
          controller.add(value);
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!controller.isClosed) {
          controller.addError(error, stackTrace);
        }
      },
    );

    _subscriptions[key] = subscription;

    _device!.cancelWhenDisconnected(subscription);

    controller.onCancel = () async {
      await subscription.cancel();
      if (identical(_subscriptions[key], subscription)) {
        _subscriptions.remove(key);
      }
      if (characteristic.isNotifying && _device?.isConnected == true) {
        await characteristic.setNotifyValue(false);
      }
    };

    await characteristic.setNotifyValue(true);

    return controller.stream;
  }

  // 4. Read: 바이트 배열 반환
  Future<List<int>> read(
    String serviceUuid,
    String characteristicUuid,
  ) async {
    final characteristic = await _getCharacteristic(
      serviceUuid,
      characteristicUuid,
    );

    if (!characteristic.properties.read) {
      throw StateError('Characteristic does not support read');
    }

    return await characteristic.read();
  }

  // 5. Write: 바이트 배열 전송
  Future<void> write(
    String serviceUuid,
    String characteristicUuid,
    List<int> data,
  ) async {
    final characteristic = await _getCharacteristic(
      serviceUuid,
      characteristicUuid,
    );

    if (!characteristic.properties.write) {
      throw StateError('Characteristic does not support write');
    }

    await characteristic.write(
      data,
      withoutResponse: false,
    );
  }

  // int32 -> 4바이트
  Future<void> writeInt(
    String serviceUuid,
    String characteristicUuid,
    int value,
  ) async {
    final data = ByteData(4);
    data.setInt32(0, value, Endian.little);

    await write(
      serviceUuid,
      characteristicUuid,
      data.buffer.asUint8List(),
    );
  }

  // float32 -> 4바이트
  Future<void> writeFloat(
    String serviceUuid,
    String characteristicUuid,
    double value,
  ) async {
    final data = ByteData(4);
    data.setFloat32(0, value, Endian.little);

    await write(
      serviceUuid,
      characteristicUuid,
      data.buffer.asUint8List(),
    );
  }

  // 수신 바이트 -> int32
  static int decodeInt(List<int> bytes) {
    if (bytes.length != 4) {
      throw FormatException('Expected 4 bytes');
    }

    final data = ByteData.sublistView(Uint8List.fromList(bytes));
    return data.getInt32(0, Endian.little);
  }

  // 수신 바이트 -> float32
  static double decodeFloat(List<int> bytes) {
    if (bytes.length != 4) {
      throw FormatException('Expected 4 bytes');
    }

    final data = ByteData.sublistView(Uint8List.fromList(bytes));
    return data.getFloat32(0, Endian.little);
  }

  // 6. 연결 해제
  Future<void> disconnect() async {
    for (final subscription in _subscriptions.values.toList()) {
      await subscription.cancel();
    }

    _subscriptions.clear();
    _characteristics.clear();

    final device = _device;
    _device = null;

    if (device != null && device.isConnected) {
      await device.disconnect();
    }
  }

  // 7. 리소스 정리
  Future<void> dispose() async {
    await disconnect();
    _scannedDevices.clear();
  }
}
