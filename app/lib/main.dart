import 'package:app/location.dart';
import 'package:app/route.dart';
import 'package:material_ui/material_ui.dart';
import 'bluetooth.dart';
import 'bluetooth_scanning_widget.dart';
import 'searching_destination_widget.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'utils.dart';
import 'dart:async';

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
  static const double arrivalThreshold = 5.0; // m
  static const Duration pollingInterval = Duration(seconds: 2);

  // TODO: 실제 BLE UUID 입력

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

  // 경로 안내 초기화
  Future<void> _initializeNavigation() async {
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

    // 첫 방위각 전송
    await _sendAzimuth();

    if (!mounted) return;

    // 즉시 위치 확인
    await _pollLocation();

    if (!mounted || _isFinished) return;

    // 이후 주기적 위치 확인
    _locationTimer = Timer.periodic(
      pollingInterval,
      (_) => _pollLocation(),
    );
  }

  // 현재 경로의 방위각을 BLE로 전송
  Future<void> _sendAzimuth() async {
    if (routed_points.length < 2) return;

    final start = routed_points.first;
    final end = routed_points.second;

    final azimuth = calculateAzimuth(start, end);

    if (!mounted) return;

    setState(() {
      _currentAzimuth = azimuth;
    });

    try {
      if (!ble.isConnected) {
        throw StateError('Bluetooth is not connected');
      }

      await ble.writeFloat(
        serviceUUID,
        clientUUID,
        azimuth,
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = '방위각 전송 실패: $e';
      });
    }
  }

  // 현재 위치 폴링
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

      setState(() {
        _currentLocation = location;
        _errorMessage = null;
      });

      // 현재 위치를 기준으로 도착 여부 확인
      await _checkArrival(location);

    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = '위치 확인 실패: $e';
      });
    } finally {
      _isPolling = false;
    }
  }

  // 목표 좌표 도착 여부 확인
  Future<void> _checkArrival(LatLng location) async {
    if (routed_points.isEmpty) {
      _finishNavigation();
      return;
    }

    final target = routed_points.first;
    final distance = calculateDistance(location, target);

    if (!mounted) return;

    setState(() {
      _distanceToNext = distance;
    });

    if (distance > arrivalThreshold) return;

    // 목표 지점 도착
    final arrivedPoint = routed_points.removeFirst();

    setState(() {
      _message =
          '좌표 (${arrivedPoint.latitude}, '
          '${arrivedPoint.longitude})에 도착';
    });

    // 모든 경로 지점을 통과한 경우
    if (routed_points.isEmpty) {
      _finishNavigation();
      return;
    }

    // 다음 목표까지 거리 갱신
    setState(() {
      _distanceToNext =
          calculateDistance(location, routed_points.first);
    });

    // 새로운 경로 방위각 전송
    await _sendAzimuth();
  }

  // 안내 종료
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
            // 최종 목적지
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

            // 현재 상태
            Text(
              _message,
              style: const TextStyle(fontSize: 17),
            ),

            const SizedBox(height: 24),

            // 현재 위치
            Text(
              '현재 위치: '
              '${_currentLocation == null
                  ? "확인 중..."
                  : _formatPoint(_currentLocation!)}',
            ),

            const SizedBox(height: 12),

            // 다음 목표 좌표
            Text(
              '다음 목표: '
              '${routed_points.isEmpty
                  ? "없음"
                  : _formatPoint(routed_points.first)}',
            ),

            const SizedBox(height: 12),

            // 남은 경로 지점
            Text(
              '남은 경로 지점: ${routed_points.length}개',
            ),

            const SizedBox(height: 12),

            // 다음 목표까지 거리
            Text(
              '다음 목표까지 거리: '
              '${_distanceToNext == null
                  ? "-"
                  : "${_distanceToNext!.toStringAsFixed(1)} m"}',
            ),

            const SizedBox(height: 12),

            // 현재 방위각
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

