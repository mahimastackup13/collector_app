import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:suchigo_collector/screens/select_ward_screen.dart';
import 'package:suchigo_collector/provider/collector_provider.dart';
import 'package:suchigo_collector/screens/welcome_screen.dart';
import 'package:suchigo_collector/services/secure_storage_serive.dart';
import 'package:suchigo_collector/services/api_client.dart';
import 'package:suchigo_collector/screens/collection_history_screen.dart';

class CollectorScreen extends StatefulWidget {
  const CollectorScreen({super.key});

  @override
  State<CollectorScreen> createState() => _CollectorScreenState();
}

class _CollectorScreenState extends State<CollectorScreen> {
  String assignedVehicleName = "HF 100";
  String assignedVehicleNo = "KL 07 DB 3592";
  int assignedBagCount = 0;
  bool isLoadingVehicle = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CollectorProvider>().fetchCollectorData();
      _loadVehicle();
    });
  }

  Future<void> _loadVehicle() async {
    if (!mounted) return;
    setState(() {
      isLoadingVehicle = true;
    });
    try {
      final phone = await SecureStorageService.getPhoneNumber() ?? "";
      final username = await SecureStorageService.getUsername() ?? "";

      // 1. Fetch dynamic collector ID from collectors list
      int? collectorId = await SecureStorageService.getCollectorId();
      if (collectorId == null) {
        final collRes = await ApiClient.instance.get('admin/collectors/');
        if (collRes.statusCode == 200 && collRes.data is List) {
          final List list = collRes.data;
          final match = list.firstWhere(
            (c) => (c['phone']?.toString() == phone && phone.isNotEmpty) ||
                   (c['username']?.toString().toLowerCase() == username.toLowerCase() && username.isNotEmpty),
            orElse: () => null,
          );
          if (match != null) {
            collectorId = match['id'];
            if (collectorId != null) {
              await SecureStorageService.saveCollectorId(collectorId);
            }
          }
        }
      }

      // If we resolved a collectorId, query the vehicle & bag status APIs
      if (collectorId != null) {
        // 2. Fetch live vehicle details
        try {
          final vehicleRes = await ApiClient.instance.get('collector/vehicle/?collector_id=$collectorId');
          if (vehicleRes.statusCode == 200 && vehicleRes.data != null) {
            final data = vehicleRes.data;
            final vName = data['vehicle_name']?.toString() ?? "";
            final vNo = data['vehicle_number']?.toString() ?? "";
            if (vName.isNotEmpty) {
              setState(() {
                assignedVehicleName = vName;
                assignedVehicleNo = vNo;
              });
              if (phone.isNotEmpty) {
                await SecureStorageService.saveAssignedVehicle(phone, vName, vNo);
              }
            }
          }
        } catch (e) {
          debugPrint("Failed to fetch live vehicle from API: $e");
        }

        // 3. Fetch live bag status
        try {
          final bagRes = await ApiClient.instance.get('collector/bag-status/?collector_id=$collectorId');
          if (bagRes.statusCode == 200 && bagRes.data != null) {
            final data = bagRes.data;
            final count = int.tryParse(data['bag_count']?.toString() ?? '0') ?? 0;
            setState(() {
              assignedBagCount = count;
            });
          }
        } catch (e) {
          debugPrint("Failed to fetch live bag status from API: $e");
        }
      } else {
        // Local storage fallback for vehicle name if offline / collectorId not resolved
        if (phone.isNotEmpty) {
          final vName = await SecureStorageService.getAssignedVehicleName(phone);
          final vNo = await SecureStorageService.getAssignedVehicleNo(phone);
          if (vName != null && vName.isNotEmpty) {
            setState(() {
              assignedVehicleName = vName;
              assignedVehicleNo = vNo ?? "";
            });
          }
        }
      }
    } catch (e) {
      debugPrint("Error loading assigned vehicle in CollectorScreen: $e");
    } finally {
      if (mounted) {
        setState(() {
          isLoadingVehicle = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CollectorProvider>();
    final hasInput =
        provider.nameController.text.isNotEmpty ||
        provider.dhLocalbodyController.text.isNotEmpty ||
        provider.wardController.text.isNotEmpty ||
        provider.selectedDhDistrict != null;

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
                  colors: [Color(0xFFE8F5E9), Color(0xFFFCFDFD)],
                ),
              ),
            ),
          ),
          // Decorative background bubble 1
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
          // Decorative background bubble 2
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

          provider.isLoading
              ? const Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(
                      Color(0xFF1E713D),
                    ),
                  ),
                )
              : SafeArea(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Custom Header
                        Padding(
                          padding: const EdgeInsets.only(
                            left: 16,
                            right: 16,
                            top: 12,
                            bottom: 4,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  const Text(
                                    "Collector Console",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 22,
                                      color: Color(0xFF1E713D),
                                    ),
                                  ),
                                ],
                              ),
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.red.withOpacity(0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: IconButton(
                                  icon: const Icon(
                                    Icons.logout_rounded,
                                    color: Colors.red,
                                  ),
                                  onPressed: () async {
                                    bool? confirm = await showDialog<bool>(
                                      context: context,
                                      builder: (context) => AlertDialog(
                                        title: const Text('Logout'),
                                        content: const Text(
                                          'Are you sure you want to logout?',
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pop(context, false),
                                            child: const Text(
                                              'Cancel',
                                              style: TextStyle(
                                                color: Colors.grey,
                                              ),
                                            ),
                                          ),
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pop(context, true),
                                            child: const Text(
                                              'Logout',
                                              style: TextStyle(
                                                color: Colors.red,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (confirm == true) {
                                      await SecureStorageService.clearAll();
                                      if (mounted) {
                                        // Reset collector console state
                                        Provider.of<CollectorProvider>(context, listen: false).clearData();
                                        Navigator.pushAndRemoveUntil(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                const WelcomeScreen(),
                                          ),
                                          (route) => false,
                                        );
                                      }
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Status Row (Greeting + On Duty indicator)
                        _buildStatusRow(provider.nameController.text),

                        const SizedBox(height: 8),

                        // Profile fields card
                        _buildProfileSection(provider),

                        const SizedBox(height: 16),

                        // Operations Hub Title
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 20),
                          child: Text(
                            "Operations Hub",
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1A3D2A),
                            ),
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 20),
                          child: Text(
                            "Launch routes and view collection progress",
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                        ),

                        const SizedBox(height: 8),

                        // Sanitary Orders Section
                        _buildOperationsSection(
                          context: context,
                          title: "Sanitary Orders",
                          subtitle:
                              "Manage household organic and domestic waste routes",
                          mainIcon: Icons.recycling_rounded,
                          primaryColor: const Color(0xFF1E713D),
                          accentColor: const Color(0xFF81C784),
                          onOrdersTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const SelectWardScreen(),
                            ),
                          ),
                          onHistoryTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const CollectionHistoryScreen(
                                reportType: "Sanitary",
                                initialIndex: 2,
                              ),
                            ),
                          ),
                        ),
 
                        // Scrap Orders Section
                        _buildOperationsSection(
                          context: context,
                          title: "Scrap Orders",
                          subtitle:
                              "Manage recyclable items, plastics, and metallic scrap",
                          mainIcon: Icons.settings_suggest_rounded,
                          primaryColor: const Color(0xFF2E5B4B),
                          accentColor: const Color(0xFF80A294),
                          onOrdersTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const SelectWardScreen(),
                            ),
                          ),
                          onHistoryTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const CollectionHistoryScreen(
                                reportType: "Scrap",
                                initialIndex: 2,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 100), // Space for FAB
                      ],
                    ),
                  ),
                ),
        ],
      ),
      bottomNavigationBar: _buildBottomNavBar(context, isHomeActive: true),
    );
  }

  Widget _buildStatusRow(String name) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Welcome Back,",
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade600,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  name.isNotEmpty ? name : "Collector Node",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E713D),
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F5E9),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFC8E6C9), width: 1),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Color(0xFF4CAF50),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x664CAF50),
                        blurRadius: 4,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  "On Duty",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E713D),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileSection(CollectorProvider provider) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
        border: Border.all(color: const Color(0xFFE8F5E9), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E713D).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.badge_outlined,
                  color: Color(0xFF1E713D),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                "Profile & Region Configuration",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E713D),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          _buildFieldRow(
            icon: Icons.map_outlined,
            label: "District",
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: provider.selectedDistrictId,
                isExpanded: true,
                icon: const Icon(Icons.keyboard_arrow_down, color: Colors.grey),
                hint: Text(
                  "Select District",
                  style: TextStyle(
                    color: Colors.grey.shade400,
                    fontSize: 15,
                    fontWeight: FontWeight.normal,
                  ),
                ),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A3D2A),
                  fontSize: 15,
                ),
                items: provider.districtsList.map((dynamic dist) {
                  final int id = dist['id'] ?? 0;
                  final String name = dist['name'] ?? 'Unknown';
                  return DropdownMenuItem<int>(
                    value: id,
                    child: Text(name),
                  );
                }).toList(),
                onChanged: provider.updateSelectedDistrict,
              ),
            ),
          ),
          const Divider(height: 24, thickness: 1, color: Color(0xFFF1F8F3)),
          _buildFieldRow(
            icon: Icons.business_outlined,
            label: "Localbody",
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: provider.selectedLocalBodyId,
                isExpanded: true,
                icon: const Icon(Icons.keyboard_arrow_down, color: Colors.grey),
                hint: Text(
                  provider.selectedDistrictId == null 
                      ? "Select District first" 
                      : "Select Local Body",
                  style: TextStyle(
                    color: Colors.grey.shade400,
                    fontSize: 15,
                    fontWeight: FontWeight.normal,
                  ),
                ),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A3D2A),
                  fontSize: 15,
                ),
                items: provider.localBodiesList.map((dynamic lb) {
                  final int id = lb['id'] ?? 0;
                  final String name = lb['name'] ?? '';
                  return DropdownMenuItem<int>(
                    value: id,
                    child: Text(name),
                  );
                }).toList(),
                onChanged: provider.selectedDistrictId == null 
                    ? null 
                    : provider.updateSelectedLocalBody,
              ),
            ),
          ),
          const Divider(height: 24, thickness: 1, color: Color(0xFFF1F8F3)),
          _buildFieldRow(
            icon: Icons.pin_drop_outlined,
            label: "Ward Details",
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: provider.selectedWardId,
                isExpanded: true,
                icon: const Icon(Icons.keyboard_arrow_down, color: Colors.grey),
                hint: Text(
                  provider.selectedLocalBodyId == null 
                      ? "Select Local Body first" 
                      : "Select Ward",
                  style: TextStyle(
                    color: Colors.grey.shade400,
                    fontSize: 15,
                    fontWeight: FontWeight.normal,
                  ),
                ),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A3D2A),
                  fontSize: 15,
                ),
                items: provider.wardsList.map((dynamic w) {
                  final int id = w['id'] ?? 0;
                  final int wardNum = w['ward_number'] ?? 0;
                  final String name = w['ward_name'] ?? 'Unknown';
                  return DropdownMenuItem<int>(
                    value: id,
                    child: Text("$wardNum - $name"),
                  );
                }).toList(),
                onChanged: provider.selectedLocalBodyId == null 
                    ? null 
                    : provider.updateSelectedWard,
              ),
            ),
          ),
          const Divider(height: 24, thickness: 1, color: Color(0xFFF1F8F3)),
          _buildFieldRow(
            icon: Icons.local_shipping_outlined,
            label: "Assigned Vehicle",
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                assignedVehicleNo.isNotEmpty
                    ? "$assignedVehicleName ($assignedVehicleNo)"
                    : assignedVehicleName,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A3D2A),
                  fontSize: 15,
                ),
              ),
            ),
          ),
          const Divider(height: 24, thickness: 1, color: Color(0xFFF1F8F3)),
          _buildFieldRow(
            icon: Icons.shopping_bag_outlined,
            label: "Bags Available",
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                "$assignedBagCount Bags",
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E713D),
                  fontSize: 15,
                ),
              ),
            ),
          ),

          if (provider.nameController.text.isNotEmpty ||
              provider.dhLocalbodyController.text.isNotEmpty ||
              provider.wardController.text.isNotEmpty ||
              provider.selectedDhDistrict != null) ...[
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: () async {
                  bool success = await provider.updateCollectorData();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          success
                              ? "Profile Saved successfully!"
                              : "Failed to save profile",
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        backgroundColor: success
                            ? const Color(0xFF1E713D)
                            : Colors.red,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    );
                  }
                },
                icon: const Icon(
                  Icons.check_circle_outline,
                  color: Colors.white,
                  size: 20,
                ),
                label: const Text(
                  "Save Profile Changes",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    letterSpacing: 0.5,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E713D),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 2,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFieldRow({
    required IconData icon,
    required String label,
    required Widget child,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(icon, color: Colors.grey.shade500, size: 20),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label.toUpperCase(),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: Colors.grey.shade500,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 2),
              child,
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildOperationsSection({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData mainIcon,
    required Color primaryColor,
    required Color accentColor,
    required VoidCallback onOrdersTap,
    required VoidCallback onHistoryTap,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
        border: Border.all(color: accentColor.withOpacity(0.3), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: accentColor.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(mainIcon, color: primaryColor, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: primaryColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          // Main Action: View Orders
          Material(
            color: primaryColor,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              onTap: onOrdersTap,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 14,
                  horizontal: 16,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.explore_outlined,
                      color: Colors.white.withOpacity(0.9),
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      "View Active Wards & Orders",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      color: Colors.white.withOpacity(0.9),
                      size: 14,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Secondary Action: View History (Outlined, Full Width)
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onHistoryTap,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 14,
                  horizontal: 16,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: primaryColor.withOpacity(0.4), width: 1.5),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.history_rounded,
                      color: primaryColor,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      "View Collection History",
                      style: TextStyle(
                        color: primaryColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      color: primaryColor,
                      size: 14,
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
                      MaterialPageRoute(
                        builder: (_) => const CollectorScreen(),
                      ),
                      (route) => false,
                    );
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 8,
                  ),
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
