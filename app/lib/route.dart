/* 
- 목적지 검색
- 도보 경로 계산
*/


import 'route_renderer_modified.dart';

import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// api 키를 가져오기 위한 클래스
class ManifestHelper{
  static const platform = MethodChannel('com.example.app/manifest');

  static Future<String?> getMetaData(String key) async {
    try {
      final String? value = await platform.invokeMethod('getMetaData', {'key':key});
      return value;
    }
    on PlatformException catch(e) {
      return null;
    }
  }
}


// 시작점과 도착점을 받아 도보 경로를 계산하기.
Future<void> routeWalking(MapsRoutes route, LatLng startPoint, LatLng endPoint) async {
  String? apiKey = await ManifestHelper.getMetaData('com.google.android.geo.API_KEY');

  if (apiKey == null) return;

  // 초기화
  route.routes.clear();

  // 경로 계산
  await route.drawRoute(
    [startPoint, endPoint],
    'example',
    Colors.black,
    apiKey,
    travelMode: TravelModes.walking
    );
}