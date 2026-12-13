/*
- 목적지 검색
- 도보 경로 계산
*/

import 'utils.dart';
import 'dart:convert';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'load_manifest.dart';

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
        return;
      }

      final Map<String, dynamic> data =
          jsonDecode(response.body) as Map<String, dynamic>;
      final List<dynamic>? routes = data['routes'] as List<dynamic>?;

      if (routes == null || routes.isEmpty) {
        return;
      }

      final Map<String, dynamic>? firstRoute =
          routes.first as Map<String, dynamic>?;
      final Map<String, dynamic>? polyline =
          firstRoute?['polyline'] as Map<String, dynamic>?;
      final String? encodedPolyline = polyline?['encodedPolyline'] as String?;

      if (encodedPolyline == null || encodedPolyline.isEmpty) {
        return;
      }

      routeCoordinates.addAll(_decodePolyline(encodedPolyline));
    } catch(e){}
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