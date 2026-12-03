/*
1. 앞 두 개를 꺼내 쓸 수 있는 큐
2. 좌표 두 개로 방위각 구하는 함수
*/

import 'dart:collection';
export 'dart:collection';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

const double DEG2RAD = pi / 180.0;
const double RAD2DEG = 180.0 / pi;

extension QueueExtension<T> on Queue<T> {
  T get second {
    if (length < 2) throw StateError('number of elements is too small: ${length}');
    return elementAt(1);
  }
}

double calculateAzimuth(LatLng startPoint, LatLng endPoint) {
  final double phi1 = startPoint.latitude*DEG2RAD,
  phi2 = endPoint.latitude*DEG2RAD,
  dlambda = (endPoint.longitude-startPoint.longitude)*DEG2RAD;

  return atan2(
    sin(dlambda) * cos(phi2),
    cos(phi1) * sin(phi2) - sin(phi1) * cos(phi2) * cos(dlambda)
    ) * RAD2DEG % 360;
}