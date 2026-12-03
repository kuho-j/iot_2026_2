/*
- 목적지 검색
- 도보 경로 계산
*/

import 'dart:collection';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;

// 기존 구조 유지를 위한 TravelModes 및 MapsRoutes 클래스
enum TravelModes { driving, bicycling, transit, walking }

class MapsRoutes {
  Queue<LatLng> routeCoordinates = Queue<LatLng>();

  Future<void> drawRoute(
    List<LatLng> points,
    String routeName,
    dynamic routeColor,
    String googleApiKey, {
    TravelModes? travelMode,
  }) async {
    routeCoordinates.clear();

    if (points.length < 2) {
      debugPrint('[Routes API] 시작점과 도착점 2개 이상이 필요합니다.');
      return;
    }

    final LatLng startPoint = points.first;
    final LatLng endPoint = points.last;
    final String apiTravelMode = _mapTravelMode(travelMode);

    final Uri uri =
        Uri.parse('https://routes.googleapis.com/directions/v2:computeRoutes');

    try {
      final http.Response response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'X-Goog-Api-Key': googleApiKey.replaceAll('"', '').trim(),
          'X-Goog-FieldMask': 'routes.polyline.encodedPolyline',
        },
        body: jsonEncode({
          'origin': {
            'location': {
              'latLng': {
                'latitude': startPoint.latitude,
                'longitude': startPoint.longitude,
              },
            },
          },
          'destination': {
            'location': {
              'latLng': {
                'latitude': endPoint.latitude,
                'longitude': endPoint.longitude,
              },
            },
          },
          'travelMode': apiTravelMode,
        }),
      );


      if (response.statusCode != 200) {
        debugPrint(
          '[Routes API] 요청 실패 (${response.statusCode}): ${response.body}',
        );
        return;
      }

      final Map<String, dynamic> data =
          jsonDecode(response.body) as Map<String, dynamic>;
      final List<dynamic>? routes = data['routes'] as List<dynamic>?;

      if (routes == null || routes.isEmpty) {
        debugPrint('[Routes API] 경로 결과가 비어 있습니다: ${response.body}');
        return;
      }

      final Map<String, dynamic>? firstRoute =
          routes.first as Map<String, dynamic>?;
      final Map<String, dynamic>? polyline =
          firstRoute?['polyline'] as Map<String, dynamic>?;
      final String? encodedPolyline = polyline?['encodedPolyline'] as String?;

      if (encodedPolyline == null || encodedPolyline.isEmpty) {
        debugPrint('[Routes API] encodedPolyline이 없습니다.');
        return;
      }

      routeCoordinates.addAll(_decodePolyline(encodedPolyline));
      debugPrint('[Routes API] 성공: ${routeCoordinates.length}개 좌표 수집');
    } catch (e, stackTrace) {
      debugPrint('[Routes API] 예외 발생: $e');
      debugPrint('$stackTrace');
    }
  }

  String _mapTravelMode(TravelModes? mode) {
    switch (mode) {
      case TravelModes.walking:
        return 'WALK';
      case TravelModes.bicycling:
        return 'BICYCLE';
      case TravelModes.transit:
        return 'TRANSIT';
      case TravelModes.driving:
      default:
        return 'DRIVE';
    }
  }

  List<LatLng> _decodePolyline(String encoded) {
    final List<LatLng> points = [];
    int index = 0;
    int lat = 0;
    int lng = 0;

    while (index < encoded.length) {
      int b;
      int shift = 0;
      int result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      final int dlat = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lat += dlat;

      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      final int dlng = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lng += dlng;

      points.add(LatLng(lat / 1e5, lng / 1e5));
    }

    return points;
  }
}

// api 키를 가져오기 위한 클래스
class ManifestHelper {
  static const MethodChannel _platform =
      MethodChannel('com.example.app.manifest');

  static Future<String?> getMetaData(
    String key, {
    bool treatEmptyAsNull = true,
  }) async {
    if (key.isEmpty) return null;

    try {
      final String? value = await _platform.invokeMethod<String>(
        'getMetaData',
        {'key': key},
      );

      if (value == null) return null;
      if (treatEmptyAsNull && value.trim().isEmpty) return null;
      return value;
    } on PlatformException catch (e) {
      debugPrint('ManifestHelper PlatformException: ${e.message}');
      return null;
    }
  }

  static Future<String?> getGoogleApiKey({bool treatEmptyAsNull = true}) {
    return getMetaData('googleAPIKey', treatEmptyAsNull: treatEmptyAsNull);
  }
}

// 시작점과 도착점을 받아 도보 경로를 계산하기 (파라미터와 Queue<LatLng> 반환 유지)
Future<Queue<LatLng>> routeWalking(
  MapsRoutes route,
  LatLng startPoint,
  LatLng endPoint,
) async {
  route.routeCoordinates.clear();

  final String? apiKey =
      await ManifestHelper.getMetaData('googleAPIKey');

  if (apiKey == null) {
    debugPrint('[Routes API] Google API Key를 가져오지 못했습니다.');
    return route.routeCoordinates;
  }

  await route.drawRoute(
    [startPoint, endPoint],
    'walking_route',
    null,
    apiKey,
    travelMode: TravelModes.transit,
  );

  return route.routeCoordinates;
}