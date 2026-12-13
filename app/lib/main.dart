import 'package:app/location.dart';
import 'package:app/route.dart';
import 'package:material_ui/material_ui.dart';
import 'bluetooth.dart';
import 'bluetooth_scanning_widget.dart';
import 'searching_destination_widget.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'utils.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';

String serverUUID = "7092d54d-464d-4b76-a4c6-a1bbe5ed86b5";
String clientUUID = "053cb7e8-d2e7-40a6-b69b-5152a7eecc8c";
String serviceUUID = "33907fbc-f16f-40fe-8597-e5d29c528844";


BLE ble = BLE();
LatLng destination = LatLng(37.420513, 126.992391);
LatLng defaultLocation = LatLng(37.420513, 126.992391);
Queue<LatLng> routed_points = Queue<LatLng>();
MapsRoutes route = MapsRoutes();

void main() {
  runApp(routeMap());
}

class routeMap extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      routes: {
        '/': (context) => HomeScreen(),
        '/connect': (context) => ConnectScreen(),
        '/search' : (context) => SearchScreen(),
        '/walking' : (context) => WalkingScreen(),
      },
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>{
  @override
  Widget build(BuildContext context) {
      return Scaffold(
        body: Center(
          child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(200, 100),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                )
              ),
              onPressed: () => Navigator.pushNamed(context, '/connect'),
              child: Text("Bluetooth: ${ble.isConnected ? "Connected" : "Disconnected"}")),
            SizedBox(
              height: 50
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(200, 100),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                )
              ),
              onPressed: () => Navigator.pushNamed(context, '/search'),
              child: Text("Search the Destination")),
            SizedBox(
              height: 50,
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(200, 100),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                )
              ),
              onPressed: () => Navigator.pushNamed(context, '/walking'),
              child: Text("Walk!")),
          ],

          )
        )
      );
  }
}

class ConnectScreen extends StatefulWidget {
  const ConnectScreen({super.key});
  @override
  State<ConnectScreen> createState() => _ConnectScreenState();
}

class _ConnectScreenState extends State<ConnectScreen>{
  @override
  Widget build(BuildContext context) {
    return BluetoothScanningWidget(ble: ble, nextRoute: "/search");
  }
}

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  bool _isRouting = false;
  Future<void> selected(LatLng point) async {
    if (_isRouting) return;
    setState(() {
      _isRouting = true;
    });
    try {
      final location = await getLocation() ?? defaultLocation;

      final points = await routeWalking(
        route,
        location,
        point,
      );
      if (!mounted) return;
      routed_points = points;
      Navigator.pushNamed(context, '/walking');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('경로 계산 실패: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isRouting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: _isRouting
            ? const CircularProgressIndicator()
            : SearchingDestinationWidget(
                onLocationSelected: selected,
              ),
      ),
    );
  }
}


class WalkingScreen extends StatefulWidget {
  const WalkingScreen({super.key});

  @override
  State<WalkingScreen> createState() => _WalkingScreenState();
}

class _WalkingScreenState extends State<WalkingScreen> {
  static const double arrivalThreshold = 20.0; // m
  static const Duration pollingInterval = Duration(seconds: 2);

  Timer? _locationTimer;

  LatLng? _destination;
  LatLng? _currentLocation;

  String _message = '경로 안내를 준비하고 있습니다.';
  String? _errorMessage;

  double? _currentAzimuth;
  double? _distanceToNext;

  bool _isPolling = false;
  bool _isFinished = false;

  @override
  void initState() {
    super.initState();
    _initializeNavigation();
  }

  void _initializeNavigation() {
    if (routed_points.isEmpty) {
      setState(() {
        _message = '경로가 없습니다.';
        _isFinished = true;
      });
      return;
    }

    setState(() {
      _destination = routed_points.last;
      _message = '경로 안내를 시작합니다.';
    });

    // 즉시 첫 위치 확인 및 방위각 전송
    _pollLocation();

    // 이후 2초마다 위치 확인 및 방위각 전송
    _locationTimer = Timer.periodic(
      pollingInterval,
      (_) => _pollLocation(),
    );
  }

  // GPS 위치 확인 -> 도착 판정 -> 방위각 전송
  Future<void> _pollLocation() async {
    if (_isPolling || _isFinished || !mounted) return;

    _isPolling = true;

    try {
      final location = await getLocation();

      if (!mounted || _isFinished) return;

      if (location == null) {
        setState(() {
          _errorMessage = '현재 위치를 가져올 수 없습니다.';
        });
        return;
      }

      // 현재 GPS 위치 갱신
      setState(() {
        _currentLocation = location;
        _errorMessage = null;
      });

      // 현재 목표 노드까지 거리 확인 및 큐 갱신
      _checkArrival(location);

      if (!mounted || _isFinished) return;

      // 현재 위치에서 새로운 목표 노드까지 방위각 전송
      await _sendAzimuth(location);

    } catch (e) {
      if (!mounted || _isFinished) return;

      setState(() {
        _errorMessage = '위치 확인 또는 BLE 전송 실패: $e';
      });
    } finally {
      _isPolling = false;
    }
  }

  // 현재 위치에서 목표 노드까지 거리 계산
  void _checkArrival(LatLng location) {
    if (routed_points.isEmpty) {
      _finishNavigation();
      return;
    }

    // GPS 오차 등에 의해 여러 노드가 5m 이내에
    // 들어와 있는 경우 연속 처리
    while (routed_points.isNotEmpty) {
      final target = routed_points.first;

      final distance = calculateDistance(
        location,
        target,
      );

      if (distance > arrivalThreshold) {
        setState(() {
          _distanceToNext = distance;
        });
        break;
      }

      // 목표 노드에 도착했으므로 큐에서 제거
      final arrivedPoint = routed_points.removeFirst();

      if (mounted) {
        setState(() {
          _message =
              '좌표 ${_formatPoint(arrivedPoint)}에 도착';
        });
      }
    }

    // 모든 목표 노드에 도착
    if (routed_points.isEmpty) {
      _finishNavigation();
    }
  }

  // 현재 GPS 위치 -> 현재 목표 노드 방위각 전송
Future<void> _sendAzimuth(LatLng location) async {
  if (routed_points.isEmpty || _isFinished) return;

  final target = routed_points.first;
  final azimuth = calculateAzimuth(location, target);

  if (!mounted) return;

  setState(() {
    _currentAzimuth = azimuth;
  });

  debugPrint('[BLE] Before write: ${ble.isConnected}');

  try {
    await ble.writeFloat(
      serviceUUID,
      clientUUID,
      azimuth,
    );

    debugPrint('[BLE] Write success: $azimuth');

  } catch (e, stackTrace) {
    debugPrint('[BLE] Write failed: $e');
    debugPrint('[BLE] After failure: ${ble.isConnected}');
    debugPrintStack(stackTrace: stackTrace);

    if (!mounted) return;

    setState(() {
      _errorMessage = 'BLE Write 실패: $e';
    });
  }
}

  // 경로 안내 종료
  void _finishNavigation() {
    _locationTimer?.cancel();

    if (!mounted) return;

    setState(() {
      _isFinished = true;
      _currentAzimuth = null;
      _distanceToNext = null;
      _message = '목적지에 도착했습니다.';
    });
  }

  String _formatPoint(LatLng point) {
    return '(${point.latitude.toStringAsFixed(6)}, '
        '${point.longitude.toStringAsFixed(6)})';
  }

  @override
  void dispose() {
    _locationTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Walking Navigation'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _destination == null
                  ? '목적지 정보가 없습니다.'
                  : '목적지 ${_formatPoint(_destination!)}'
                    '로의 안내를 시작합니다.',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 30),

            Text(
              _message,
              style: const TextStyle(fontSize: 17),
            ),

            const SizedBox(height: 24),

            Text(
              '현재 위치: '
              '${_currentLocation == null
                  ? "확인 중..."
                  : _formatPoint(_currentLocation!)}',
            ),

            const SizedBox(height: 12),

            Text(
              '다음 목표: '
              '${routed_points.isEmpty
                  ? "없음"
                  : _formatPoint(routed_points.first)}',
            ),

            const SizedBox(height: 12),

            Text(
              '남은 경로 지점: ${routed_points.length}개',
            ),

            const SizedBox(height: 12),

            Text(
              '다음 목표까지 거리: '
              '${_distanceToNext == null
                  ? "-"
                  : "${_distanceToNext!.toStringAsFixed(1)} m"}',
            ),

            const SizedBox(height: 12),

            Text(
              '방위각: '
              '${_currentAzimuth == null
                  ? "-"
                  : "${_currentAzimuth!.toStringAsFixed(1)}°"}',
            ),

            const SizedBox(height: 24),

            if (_errorMessage != null)
              Text(
                _errorMessage!,
                style: const TextStyle(color: Colors.red),
              ),

            if (_isFinished)
              const Text(
                '안내 종료',
                style: TextStyle(
                  fontSize: 20,
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
