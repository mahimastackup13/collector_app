import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:suchigo_collector/screens/order_screen.dart';
import 'package:suchigo_collector/screens/collector_screen.dart';
import 'package:suchigo_collector/services/api_client.dart';
import 'package:suchigo_collector/services/secure_storage_serive.dart';
import 'package:dio/dio.dart';

class SelectWardScreen extends StatefulWidget {
  const SelectWardScreen({super.key});

  @override
  State<SelectWardScreen> createState() => _SelectWardScreenState();
}

class _SelectWardScreenState extends State<SelectWardScreen> {
  TextEditingController searchController = TextEditingController();
  String userLocation = "Fetching location...";

  List<Map<String, dynamic>> wards = [];
  List<Map<String, dynamic>> filteredWards = [];
  bool isLoading = true;
  String errorMessage = '';

  @override
  void initState() {
    super.initState();
    getLocation();
    fetchWardsData();

    searchController.addListener(() {
      filterWards();
    });
  }

  Future<void> fetchWardsData() async {
    setState(() {
      isLoading = true;
      errorMessage = '';
    });

    try {
      int localBodyId = await SecureStorageService.getLocalBodyId() ?? 13; // default Kalamassery
      String? savedWardName = await SecureStorageService.getWardName();
      if (savedWardName != null) {
        savedWardName = savedWardName.trim().toLowerCase();
      }
      
      // Fetch wards from API
      final wardsResponse = await ApiClient.instance.get(
        'wards/?local_body_id=$localBodyId',
        options: Options(extra: {'noAuth': true}),
      );

      // Fetch locations/pickups from API
      final pickupsResponse = await ApiClient.instance.get('locations/');

      final List<dynamic> wardsJson = wardsResponse.data is List ? wardsResponse.data : [];
      final List<dynamic> pickupsJson = pickupsResponse.data is List 
          ? pickupsResponse.data 
          : (pickupsResponse.data is Map && pickupsResponse.data['results'] is List)
              ? pickupsResponse.data['results'] as List<dynamic>
              : [];

      // Parse pickups into dynamic list
      final List<Map<String, dynamic>> pickupsList = pickupsJson
          .whereType<Map<String, dynamic>>()
          .toList();

      List<Map<String, dynamic>> resolvedWards = [];

      if (wardsJson.isNotEmpty) {
        for (var w in wardsJson) {
          final String wardName = (w['ward_name'] ?? '').toString();
          final int wardNum = w['ward_number'] ?? 0;
          final String displayName = wardNum > 0 ? "$wardNum - $wardName" : wardName;

          if (wardName.isEmpty) continue;

          // If the collector has a saved ward, filter to only show that ward
          if (savedWardName != null && savedWardName.isNotEmpty) {
            final String normalizedWardName = wardName.trim().toLowerCase();
            final String normalizedDisplayName = displayName.trim().toLowerCase();
            final String normalizedWardNum = wardNum.toString().trim();
            if (normalizedWardName != savedWardName && 
                normalizedDisplayName != savedWardName &&
                normalizedWardNum != savedWardName) {
              continue; // Skip wards that do not match the collector's selected ward
            }
          }

          // Count pickups in this ward (case insensitive check)
          int pending = 0;
          int completed = 0;

          for (var p in pickupsList) {
            final String pickupWard = (p['ward'] ?? '').toString().trim().toLowerCase();
            // Match against wardName, displayName, or number
            if (pickupWard == wardName.toLowerCase() || 
                pickupWard == displayName.toLowerCase() ||
                pickupWard == wardNum.toString()) {
              final String status = (p['status'] ?? 'pending').toString().toLowerCase();
              if (status == 'completed' || status == 'success') {
                completed++;
              } else {
                pending++;
              }
            }
          }

          resolvedWards.add({
            "name": displayName,
            "ward_value": wardName, // Keep raw ward value to filter by
            "red": pending,
            "black": completed,
          });
        }
      }

      // If resolvedWards is empty, extract unique wards directly from active pickups
      if (resolvedWards.isEmpty && pickupsList.isNotEmpty) {
        final Map<String, List<Map<String, dynamic>>> grouped = {};
        for (var p in pickupsList) {
          final String wName = (p['ward'] ?? '').toString().trim();
          if (wName.isNotEmpty) {
            if (savedWardName != null && savedWardName.isNotEmpty) {
              if (wName.toLowerCase() != savedWardName) {
                continue; // Skip if it doesn't match selected ward
              }
            }
            grouped.putIfAbsent(wName, () => []).add(p);
          }
        }

        grouped.forEach((wName, list) {
          int pending = 0;
          int completed = 0;
          for (var p in list) {
            final String status = (p['status'] ?? 'pending').toString().toLowerCase();
            if (status == 'completed' || status == 'success') {
              completed++;
            } else {
              pending++;
            }
          }
          resolvedWards.add({
            "name": wName,
            "ward_value": wName,
            "red": pending,
            "black": completed,
          });
        });
      }

      // Fallback to mock data if absolutely everything is empty
      if (resolvedWards.isEmpty) {
        resolvedWards = [
          {"name": "RAJAGIRI", "ward_value": "RAJAGIRI", "red": 1, "black": 0},
          {"name": "NORTH KALAMASSERY", "ward_value": "NORTH KALAMASSERY", "red": 0, "black": 1},
          {"name": "H M T JUNCTION", "ward_value": "H M T JUNCTION", "red": 1, "black": 0},
          {"name": "ROCKWELL", "ward_value": "ROCKWELL", "red": 0, "black": 1},
          {"name": "VIDAKKUZHA", "ward_value": "VIDAKKUZHA", "red": 0, "black": 1},
          {"name": "PIPELINE", "ward_value": "PIPELINE", "red": 0, "black": 1},
          {"name": "THEVAKKAL", "ward_value": "THEVAKKAL", "red": 0, "black": 1},
          {"name": "PULIYAMPURAM", "ward_value": "PULIYAMPURAM", "red": 0, "black": 3},
        ];
      }

      setState(() {
        wards = resolvedWards;
        filteredWards = resolvedWards;
        isLoading = false;
      });
    } catch (e) {
      debugPrint("Error fetching select ward details: $e");
      final fallback = [
        {"name": "RAJAGIRI", "ward_value": "RAJAGIRI", "red": 1, "black": 0},
        {"name": "NORTH KALAMASSERY", "ward_value": "NORTH KALAMASSERY", "red": 0, "black": 1},
        {"name": "H M T JUNCTION", "ward_value": "H M T JUNCTION", "red": 1, "black": 0},
        {"name": "ROCKWELL", "ward_value": "ROCKWELL", "red": 0, "black": 1},
        {"name": "VIDAKKUZHA", "ward_value": "VIDAKKUZHA", "red": 0, "black": 1},
        {"name": "PIPELINE", "ward_value": "PIPELINE", "red": 0, "black": 1},
        {"name": "THEVAKKAL", "ward_value": "THEVAKKAL", "red": 0, "black": 1},
        {"name": "PULIYAMPURAM", "ward_value": "PULIYAMPURAM", "red": 0, "black": 3},
      ];
      setState(() {
        wards = fallback;
        filteredWards = fallback;
        isLoading = false;
      });
    }
  }

  void filterWards() {
    String query = searchController.text.toLowerCase();
    setState(() {
      filteredWards = wards
          .where((w) => w["name"].toLowerCase().contains(query))
          .toList();
    });
  }

  Future<void> getLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() => userLocation = "Enable GPS");
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      setState(() => userLocation = "Location permission denied");
      return;
    }

    Position pos = await Geolocator.getCurrentPosition();
    setState(() {
      userLocation = "${pos.latitude}, ${pos.longitude}";
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFCFDFD),
      body: Stack(
        children: [
          // Background Gradient
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFFE8F5E9),
                    Color(0xFFFCFDFD),
                  ],
                ),
              ),
            ),
          ),
          // Decorative background bubbles
          Positioned(
            top: -80,
            right: -80,
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFC8E6C9).withOpacity(0.4),
              ),
            ),
          ),
          Positioned(
            bottom: 120,
            left: -120,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFE2F2DF).withOpacity(0.3),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Premium Header Bar
                Padding(
                  padding: const EdgeInsets.only(left: 12, right: 16, top: 12, bottom: 8),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF1E713D)),
                        onPressed: () => Navigator.pop(context),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Select Ward",
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1E713D),
                              ),
                            ),
                            if (userLocation.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  const Icon(Icons.my_location_rounded, size: 12, color: Colors.grey),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      userLocation,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.grey.shade600,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 16,
                          offset: const Offset(0, -6),
                        ),
                      ],
                      border: Border.all(
                        color: const Color(0xFFE8F5E9),
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      children: [
                        // SEARCH + ACCEPTED BUTTON ROW
                        Row(
                          children: [
                            // Search Field
                            Expanded(
                              child: Container(
                                height: 50,
                                padding: const EdgeInsets.symmetric(horizontal: 14),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF4FBF4),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: const Color(0xFFC8E6C9).withOpacity(0.5),
                                    width: 1,
                                  ),
                                ),
                                child: Center(
                                  child: TextField(
                                    controller: searchController,
                                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                                    decoration: InputDecoration(
                                      border: InputBorder.none,
                                      hintText: "Search ward name...",
                                      hintStyle: TextStyle(color: Colors.grey.shade500),
                                      prefixIcon: const Icon(Icons.search_rounded, color: Colors.grey),
                                      prefixIconConstraints: const BoxConstraints(minWidth: 32, minHeight: 20),
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(width: 10),

                            // Accepted Button
                            Material(
                              color: const Color(0xFFE8F5E9),
                              borderRadius: BorderRadius.circular(16),
                              child: InkWell(
                                onTap: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text("Accepted filter applied"),
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                },
                                borderRadius: BorderRadius.circular(16),
                                child: Container(
                                  height: 50,
                                  padding: const EdgeInsets.symmetric(horizontal: 16),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: const Color(0xFFC8E6C9),
                                      width: 1.5,
                                    ),
                                  ),
                                  child: const Center(
                                    child: Text(
                                      "Accepted",
                                      style: TextStyle(
                                        color: Color(0xFF1E713D),
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 14),

                        // GO TO ORDERS BUTTON
                        Material(
                          color: const Color(0xFF1E713D),
                          borderRadius: BorderRadius.circular(16),
                          elevation: 2,
                          child: InkWell(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const OrdersScreen(),
                                ),
                              );
                            },
                            borderRadius: BorderRadius.circular(16),
                            child: SizedBox(
                              width: double.infinity,
                              height: 52,
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.assignment_outlined, color: Colors.white, size: 20),
                                  SizedBox(width: 8),
                                  Text(
                                    "Go to Orders List",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 18),
                                ],
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 20),

                        // Section Title
                        Row(
                          children: [
                            const Icon(Icons.map_rounded, size: 18, color: Colors.grey),
                            const SizedBox(width: 8),
                            Text(
                              "Available Wards (${filteredWards.length})",
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 10),

                        // WARD LIST
                        Expanded(
                          child: isLoading
                              ? const Center(
                                  child: CircularProgressIndicator(
                                    valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF1E713D)),
                                  ),
                                )
                              : ListView.builder(
                                  physics: const BouncingScrollPhysics(),
                                  itemCount: filteredWards.length,
                                  itemBuilder: (context, i) {
                                    var w = filteredWards[i];
                                    return wardTile(index: i + 1, data: w);
                                  },
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomNavBar(context),
    );
  }

  Widget wardTile({required int index, required Map data}) {
    final int pending = data["red"] ?? 0;
    final int completed = data["black"] ?? 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFF1F8F3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.015),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => OrdersScreen(
                  wardFilter: (data['ward_value'] ?? data['name']).toString(),
                ),
              ),
            );
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text("Ward '${data['name']}' selected"),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            );
          },
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Stylized Index Circle
                Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE8F5E9),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      "$index",
                      style: const TextStyle(
                        color: Color(0xFF1E713D),
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                
                // Ward Name and Status Chips below it
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data['name'].toString().toUpperCase(),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1A3D2A),
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          _buildStatusChip(
                            label: "$pending Pending",
                            icon: Icons.error_outline_rounded,
                            backgroundColor: pending > 0 
                                ? const Color(0xFFFFEBEE) 
                                : const Color(0xFFF5F5F5),
                            textColor: pending > 0 
                                ? const Color(0xFFC62828) 
                                : Colors.grey.shade500,
                          ),
                          const SizedBox(width: 8),
                          _buildStatusChip(
                            label: "$completed Taken",
                            icon: Icons.check_circle_outline_rounded,
                            backgroundColor: completed > 0 
                                ? const Color(0xFFE8F5E9) 
                                : const Color(0xFFF5F5F5),
                            textColor: completed > 0 
                                ? const Color(0xFF2E7D32) 
                                : Colors.grey.shade500,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(width: 8),
                const Icon(Icons.arrow_forward_ios_rounded, color: Colors.grey, size: 14),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusChip({
    required String label,
    required IconData icon,
    required Color backgroundColor,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: textColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNavBar(BuildContext context, {bool isHomeActive = false}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Container(
          height: 60,
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              GestureDetector(
                onTap: () {
                  if (!isHomeActive) {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (_) => const CollectorScreen()),
                      (route) => false,
                    );
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                  decoration: BoxDecoration(
                    color: isHomeActive 
                        ? const Color(0xFF1E713D).withOpacity(0.1) 
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.home_rounded,
                        color: isHomeActive 
                            ? const Color(0xFF1E713D) 
                            : Colors.grey.shade500,
                        size: 24,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        "Home",
                        style: TextStyle(
                          color: isHomeActive 
                              ? const Color(0xFF1E713D) 
                              : Colors.grey.shade600,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
