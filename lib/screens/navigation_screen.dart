import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:dio/dio.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:suchigo_collector/model/order_model.dart';

class NavigationScreen extends StatefulWidget {
  final OrderModel order;

  const NavigationScreen({super.key, required this.order});

  @override
  State<NavigationScreen> createState() => _NavigationScreenState();
}

class _NavigationScreenState extends State<NavigationScreen> {
  final MapController _mapController = MapController();
  
  bool _isLoading = true;
  String _loadingMessage = "Initializing map...";
  
  LatLng _collectorPos = const LatLng(10.0538, 76.3213); // Default Kalamassery
  LatLng _destinationPos = const LatLng(10.0638, 76.3313); // Default destination offset
  List<LatLng> _routeLatLngs = [];
  
  int _etaMinutes = 5;
  double _distanceLeft = 1.6; // in km
  double _carAngle = 0.0;
  
  String _currentInstruction = "Loading driving route...";

  @override
  void initState() {
    super.initState();
    _initializeNavigation();
  }

  Future<void> _initializeNavigation() async {
    try {
      // 1. Get current GPS position
      setState(() => _loadingMessage = "Getting your GPS location...");
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      
      LatLng startPos = const LatLng(10.0538, 76.3213); // Default
      if (permission == LocationPermission.always || permission == LocationPermission.whileInUse) {
        Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
        );
        startPos = LatLng(position.latitude, position.longitude);
      }
      
      // 2. Geocode the customer's full address
      setState(() => _loadingMessage = "Locating customer address...");
      LatLng endPos;
      try {
        final address = widget.order.fullAddress;
        if (address.isNotEmpty && address != "No Address Provided") {
          List<Location> locations = await locationFromAddress(address);
          if (locations.isNotEmpty) {
            endPos = LatLng(locations.first.latitude, locations.first.longitude);
          } else {
            endPos = LatLng(startPos.latitude + 0.01, startPos.longitude + 0.01);
          }
        } else {
          endPos = LatLng(startPos.latitude + 0.01, startPos.longitude + 0.01);
        }
      } catch (_) {
        // Fallback: place it slightly offset from starting location
        endPos = LatLng(startPos.latitude + 0.005, startPos.longitude + 0.005);
      }

      // 3. Fetch OSRM real driving route polyline
      setState(() => _loadingMessage = "Fetching real-time driving route...");
      List<LatLng> routePoints = [];
      try {
        final url = 'https://router.project-osrm.org/route/v1/driving/'
            '${startPos.longitude},${startPos.latitude};'
            '${endPos.longitude},${endPos.latitude}'
            '?overview=full&geometries=geojson';
        
        final response = await Dio().get(url);
        if (response.statusCode == 200 && response.data != null) {
          final routes = response.data['routes'] as List;
          if (routes.isNotEmpty) {
            final geometry = routes[0]['geometry'];
            final coords = geometry['coordinates'] as List;
            for (var c in coords) {
              routePoints.add(LatLng(c[1].toDouble(), c[0].toDouble()));
            }
          }
        }
      } catch (e) {
        debugPrint("OSRM routing failed, using fallback straight route: $e");
      }

      // Fallback straight route if OSRM failed
      if (routePoints.isEmpty) {
        routePoints = [
          startPos,
          LatLng(startPos.latitude + 0.001, startPos.longitude + 0.001),
          LatLng(startPos.latitude + 0.003, startPos.longitude + 0.003),
          endPos,
        ];
      }

      double totalDist = 0.0;
      final Distance distance = const Distance();
      for (int i = 0; i < routePoints.length - 1; i++) {
        totalDist += distance.as(LengthUnit.Meter, routePoints[i], routePoints[i + 1]);
      }
      totalDist = totalDist / 1000.0; // km

      double angle = 0.0;
      if (routePoints.length >= 2) {
        double dy = routePoints[1].latitude - routePoints[0].latitude;
        double dx = routePoints[1].longitude - routePoints[0].longitude;
        angle = atan2(dy, dx);
      }

      setState(() {
        _collectorPos = startPos;
        _destinationPos = endPos;
        _routeLatLngs = routePoints;
        _distanceLeft = totalDist;
        _etaMinutes = max(2, (totalDist * 2.0).round());
        _carAngle = angle;
        _currentInstruction = "Route to Customer Location";
        _isLoading = false;
      });

      // Auto-fit camera bounds to display the entire static route
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _routeLatLngs.isNotEmpty) {
          _mapController.fitCamera(
            CameraFit.coordinates(
              coordinates: _routeLatLngs,
              padding: const EdgeInsets.only(top: 120, left: 40, right: 40, bottom: 320),
            ),
          );
        }
      });
    } catch (e) {
      debugPrint("Error initializing map navigation: $e");
      final fallbackRoute = [
        _collectorPos,
        _destinationPos,
      ];
      setState(() {
        _routeLatLngs = fallbackRoute;
        _distanceLeft = 1.6;
        _etaMinutes = 5;
        _currentInstruction = "Error loading driving route";
        _isLoading = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _routeLatLngs.isNotEmpty) {
          _mapController.fitCamera(
            CameraFit.coordinates(
              coordinates: _routeLatLngs,
              padding: const EdgeInsets.only(top: 120, left: 40, right: 40, bottom: 320),
            ),
          );
        }
      });
    }
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // 1. Live Google Map View (using Google Maps Tile layer)
          if (!_isLoading)
            Positioned.fill(
              child: FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: _collectorPos,
                  initialZoom: 15.0,
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://mt1.google.com/vt/lyrs=m&x={x}&y={y}&z={z}',
                    userAgentPackageName: 'com.suchigo.collector',
                  ),
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: _routeLatLngs,
                        strokeWidth: 6.0,
                        color: const Color(0xFF1E713D),
                      ),
                    ],
                  ),
                  MarkerLayer(
                    markers: [
                      // Collector Moving Marker (Swiggy vehicle)
                      Marker(
                        point: _collectorPos,
                        width: 44,
                        height: 44,
                        child: Transform.rotate(
                          angle: -_carAngle + (pi / 2),
                          child: Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFF1E713D),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                              boxShadow: const [
                                BoxShadow(color: Colors.black26, blurRadius: 6),
                              ],
                            ),
                            child: const Icon(
                              Icons.navigation,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                        ),
                      ),
                      // Destination customer point pin marker
                      Marker(
                        point: _destinationPos,
                        width: 40,
                        height: 40,
                        child: const Icon(
                          Icons.location_on,
                          color: Colors.red,
                          size: 40,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

          // 2. Loading Indicator Screen
          if (_isLoading)
            Positioned.fill(
              child: Container(
                color: Colors.white,
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF1E713D)),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _loadingMessage,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1A3D2A),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // 3. Custom App Bar back button
          if (!_isLoading)
            Positioned(
              top: 50,
              left: 20,
              child: CircleAvatar(
                backgroundColor: Colors.white,
                child: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Color(0xFF1E713D)),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),

          // 4. Top dynamic direction banner
          if (!_isLoading)
            Positioned(
              top: 50,
              left: 80,
              right: 20,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E713D),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [
                    BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 4)),
                  ],
                ),
                child: Row(
                  children: [
                    const Icon(Icons.navigation_outlined, color: Colors.white, size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _currentInstruction,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            "Total distance: ${_distanceLeft.toStringAsFixed(1)} km",
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // 5. Bottom Swiggy-like Details Card
          if (!_isLoading)
            Positioned(
              left: 20,
              right: 20,
              bottom: 30,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: const [
                    BoxShadow(color: Colors.black12, blurRadius: 15, offset: Offset(0, -2)),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Upper row: ETA details
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "$_etaMinutes mins",
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF1E713D),
                              ),
                            ),
                            Text(
                              "${_distanceLeft.toStringAsFixed(1)} km left to customer",
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F8F3),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            "ETD: ${DateTime.now().add(Duration(minutes: _etaMinutes)).toString().split(' ')[1].substring(0, 5)}",
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1E713D),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 30, thickness: 1),

                    // Middle row: Customer details
                    Row(
                      children: [
                        const CircleAvatar(
                          backgroundColor: Color(0xFFE8F5E9),
                          radius: 20,
                          child: Icon(Icons.person, color: Color(0xFF1E713D)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.order.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: Color(0xFF1A3D2A),
                                ),
                              ),
                              Text(
                                widget.order.fullAddress,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Main Action: Open Google Maps App
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          final urlString = 'https://www.google.com/maps/dir/?api=1&origin=${_collectorPos.latitude},${_collectorPos.longitude}&destination=${_destinationPos.latitude},${_destinationPos.longitude}&travelmode=driving';
                          final Uri url = Uri.parse(urlString);
                          try {
                            final launched = await launchUrl(
                              url,
                              mode: LaunchMode.externalApplication,
                            );
                            if (!launched && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Could not launch Google Maps app.'),
                                ),
                              );
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Error launching Google Maps: $e'),
                                ),
                              );
                            }
                          }
                        },
                        icon: const Icon(Icons.map, color: Colors.white),
                        label: const Text(
                          "Open in Google Maps App",
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4285F4),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 2,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Secondary Action: Reached Location
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(context); // Close navigation screen and return to detail screen
                        },
                        icon: const Icon(Icons.check_circle_outline, color: Colors.white),
                        label: const Text(
                          "I have Reached Location",
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1E713D),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
