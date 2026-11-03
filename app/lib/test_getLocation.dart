import 'route.dart';
import 'location.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import 'package:flutter/material.dart';

void main() {
  runApp(displayLocation());
}

class displayLocation extends StatefulWidget {
  const displayLocation({super.key});
  
  @override
  State<displayLocation> createState() => _displayLocationState();

}

class _displayLocationState extends State<displayLocation> {
  LatLng location = LatLng(0, 0);

  void updateLocation() async {
    LatLng updatedLocation = await getLocation() ?? LatLng(1, 1);

    if (!mounted) return;

    setState(() {
      location = updatedLocation;
    });
  }


  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body:Center(
          child: 
    Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text("latitude: ${location.latitude}, longitude: ${location.longitude}"),

        ElevatedButton(onPressed: updateLocation, child: Text("update location")),
      ],
    )
        )
      ));
  }
  

}