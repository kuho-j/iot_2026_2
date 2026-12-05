
import 'package:material_ui/material_ui.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import 'bluetooth.dart';

class BluetoothScanningWidget extends StatefulWidget {
  final BLE ble;
  final String nextRoute;

  const BluetoothScanningWidget({
    super.key,
    required this.ble,
    required this.nextRoute,
  });

  @override
  State<BluetoothScanningWidget> createState() =>
      _BluetoothScanningWidgetState();
}

class _BluetoothScanningWidgetState
    extends State<BluetoothScanningWidget> {

  List<ScanResult> bleScanResults = [];

  bool isScanning = false;
  bool isConnecting = false;
  String? errorMessage;

  @override
  void initState() {
    super.initState();

    // 첫 프레임을 렌더링한 뒤 스캔 시작
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _scan();
      }
    });
  }

  Future<void> _scan() async {
    if (isScanning) return;

    setState(() {
      isScanning = true;
      errorMessage = null;
    });

    try {
      final results = await widget.ble.scan();

      if (!mounted) return;

      setState(() {
        bleScanResults = results;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          isScanning = false;
        });
      }
    }
  }

  Future<void> _connect(String deviceName) async {
    if (isConnecting) return;

    setState(() {
      isConnecting = true;
      errorMessage = null;
    });

    try {
      await widget.ble.connect(deviceName);

      if (!mounted) return;

      setState(() {});
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          isConnecting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.ble.isConnected) {
      return Scaffold(
        appBar: AppBar(
          title: const Text("Bluetooth Connected"),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                "Device ${widget.ble.connectedDevice?.advName} "
                "is connected.",
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pushNamed(context, widget.nextRoute);
                },
                child: const Text("Press to route"),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Connecting Bluetooth"),
        actions: [
          IconButton(
            onPressed: isScanning ? null : _scan,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          if (isScanning)
            const LinearProgressIndicator(),

          if (errorMessage != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                errorMessage!,
                style: const TextStyle(color: Colors.red),
              ),
            ),

          Expanded(
            child: RefreshIndicator(
              onRefresh: _scan,
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: bleScanResults.length,
                itemBuilder: (context, index) {
                  final result = bleScanResults[index];
                  final deviceName = result.device.advName;

                  return ListTile(
                    title: Text(
                      deviceName.isEmpty
                          ? "Unknown Device"
                          : deviceName,
                    ),
                    subtitle: Text(
                      result.device.remoteId.toString(),
                    ),
                    trailing: const Text("Connect"),
                    onTap: isConnecting || deviceName.isEmpty
                        ? null
                        : () => _connect(deviceName),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
