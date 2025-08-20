import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:dio/dio.dart';

class GoogleMapScreen extends StatefulWidget {
  const GoogleMapScreen({Key? key}) : super(key: key);

  @override
  _GoogleMapScreenState createState() => _GoogleMapScreenState();
}

class _GoogleMapScreenState extends State<GoogleMapScreen> {
  GoogleMapController? mapController;
  LatLng? currentLatLng;
  String currentAddress = "Fetching location...";
  final Dio dio = Dio();

  @override
  void initState() {
    super.initState();
    _initLocation();
  }

  /// Initialize location and start listening for changes
  Future<void> _initLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    // Check if services are enabled
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Location services are disabled")),
      );
      return;
    }

    // Permissions
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return;
    }
    if (permission == LocationPermission.deniedForever) return;

    // Get current position
    final pos = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.best,
    );
    setState(() {
      currentLatLng = LatLng(pos.latitude, pos.longitude);
    });
    _getAddressFromLatLng(pos.latitude, pos.longitude);

    // Stream location updates
    Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.best,
        distanceFilter: 10,
      ),
    ).listen((Position position) {
      setState(() {
        currentLatLng = LatLng(position.latitude, position.longitude);
      });
      _getAddressFromLatLng(position.latitude, position.longitude);

      // Move camera smoothly
      mapController?.animateCamera(
        CameraUpdate.newLatLng(currentLatLng!),
      );
    });
  }

  /// Reverse Geocoding using Google API + Dio
  Future<void> _getAddressFromLatLng(double lat, double lng) async {
    const apiKey = "YOUR_GOOGLE_MAPS_API_KEY"; // <-- Replace with your key
    final url =
        "https://maps.googleapis.com/maps/api/geocode/json?latlng=$lat,$lng&key=$apiKey";

    try {
      final response = await dio.get(url);
      if (response.data["status"] == "OK") {
        final results = response.data["results"];
        if (results.isNotEmpty) {
          setState(() {
            currentAddress = results[0]["formatted_address"];
          });
        }
      } else {
        setState(() {
          currentAddress = "Unknown location";
        });
      }
    } catch (e) {
      setState(() {
        currentAddress = "Error fetching address";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Google Map - Live Location"),
        backgroundColor: Colors.blueAccent,
      ),
      body: currentLatLng == null
          ? const Center(child: CircularProgressIndicator())
          : Stack(
        children: [
          /// Google Map
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: currentLatLng!,
              zoom: 16,
            ),
            markers: {
              Marker(
                markerId: const MarkerId("current"),
                position: currentLatLng!,
                infoWindow: InfoWindow(title: "You are here"),
                icon: BitmapDescriptor.defaultMarkerWithHue(
                    BitmapDescriptor.hueAzure),
              ),
            },
            onMapCreated: (GoogleMapController controller) {
              mapController = controller;
            },
            myLocationEnabled: true,
            myLocationButtonEnabled: true,
            compassEnabled: true,
            zoomControlsEnabled: false,
          ),

          /// Address Widget
          Positioned(
            bottom: 20,
            left: 20,
            right: 20,
            child: Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              color: Colors.white,
              elevation: 6,
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Row(
                  children: [
                    const Icon(Icons.location_on,
                        color: Colors.red, size: 28),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        currentAddress,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
