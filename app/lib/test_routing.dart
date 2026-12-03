import 'dart:collection';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'searching_destination_widget.dart';
//import 'route_renderer_modified.dart';
import 'route.dart';
import 'package:material_ui/material_ui.dart';
import 'location.dart';


void main() {
  runApp(RouteApp());
}

class RouteApp extends StatefulWidget {
  const RouteApp({super.key});
  @override
  State<RouteApp> createState() => _routeAppState();
}

class _routeAppState extends State<RouteApp> {
  static const LatLng defaultLocation = LatLng(37.420513, 126.992391);
  static Queue<LatLng> routed_points = Queue<LatLng>();
  static MapsRoutes route = MapsRoutes();
  static String showText = ""; 

  // 목적지가 선택되었을때
  void selected(LatLng point) async {
    // 기존 목록 초기화
    routed_points.clear();
    routed_points = await routeWalking(route, await getLocation() ?? defaultLocation, point);
    pressed();
  }

  void pressed() {
    if (routed_points.isEmpty) {
      setState(() {
        showText = "End";
      });
      return;
    }
    setState(() {
      showText = "${routed_points.first.latitude}, ${routed_points.first.longitude}";
    });
    routed_points.removeFirst();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child:
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SearchingDestinationWidget(onLocationSelected: selected,),
              ElevatedButton(onPressed: pressed, child: Text(showText))
            ],
          ),
        )
      ),
    );
  }
}