/* 현재 위치 받아오기 */

import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

bool serviceEnabled = false;
LocationPermission permission = LocationPermission.denied;

// 위치 권한 체크
Future<bool> checkPermission() async {
  // 위치 서비스가 켜졌는지 확인
  serviceEnabled = await Geolocator.isLocationServiceEnabled();
  if (!serviceEnabled) {
    return false;
  }
  
  // 위치 권한 확인
  permission = await Geolocator.checkPermission();
  
  if (permission == LocationPermission.always || permission == LocationPermission.whileInUse) {
    return true;
  }

  permission = await Geolocator.requestPermission();

  if (permission == LocationPermission.always || permission == LocationPermission.whileInUse) {
    return true;
  }

  return false;
  
}

// 현재 위치를 LatLng 으로 가져오기
Future<LatLng?> getLocation() async {
  if (await checkPermission()) {
    Position position = await Geolocator.getCurrentPosition();
    return LatLng(position.latitude, position.longitude);
  }
  return null;
}