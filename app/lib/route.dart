import 'dart:collection';

import 'route_renderer_modified.dart';

import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter/material.dart';


// MapsRoutes route = MapsRoutes();


// 시작점과 도착점을 받아 도보 경로를 계산하기.
Future<void> routePolylines(MapsRoutes route, LatLng startPoint, LatLng endPoint) async {
  // 초기화
  route.routes.clear();

  // 경로 계산
  await route.drawRoute(
    [startPoint, endPoint],
    'example',
    Colors.black,
    '...',
    travelMode: TravelModes.walking
    );
  
}