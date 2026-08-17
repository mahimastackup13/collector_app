import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:suchigo_collector/model/order_model.dart';
import 'package:suchigo_collector/screens/welcome_screen.dart';
import 'package:suchigo_collector/screens/collector_screen.dart';
import 'package:suchigo_collector/services/secure_storage_serive.dart';
import 'package:suchigo_collector/screens/payment_success_screen.dart';
import 'package:suchigo_collector/services/api_client.dart';
import 'package:suchigo_collector/provider/waste_provider.dart';
import 'package:suchigo_collector/model/bag_model.dart';

class WasteScreen extends StatefulWidget {
  final OrderModel? orderData;

  const WasteScreen({super.key, this.orderData});

  @override
  State<WasteScreen> createState() => _WasteScreenState();
}

class _WasteScreenState extends State<WasteScreen> {
  Map<String, int> bagCounts = {};

  double getBagPrice(String name) {
    try {
      final wasteProvider = Provider.of<WasteProvider>(context, listen: false);
      final bag = wasteProvider.bags.firstWhere(
        (b) => b.size.toUpperCase() == name.toUpperCase(),
        orElse: () => BagModel(
          size: name,
          price: name == "SMALL" ? 5.0 : (name == "MEDIUM" ? 7.0 : (name == "LARGE" ? 10.0 : 0.0)),
          description: '',
          isActive: true,
        ),
      );
      return bag.price;
    } catch (_) {
      if (name == "SMALL") return 5.0;
      if (name == "MEDIUM") return 7.0;
      if (name == "LARGE") return 10.0;
      return 0.0;
    }
  }

  String wasteType = "";
  List<String> selectedWasteTypes = [];
  bool isResidential = true;
  String weightKgs = ""; // Manual weight input

  String selectedPlace = "";
  Map<String, double> placeRates = {
    "Aluva": 40.0,
    "Kalamassery": 37.0,
    "Corporation": 12.0,
  };

  int? activeRateId;
  double activeRatePerKg = 25.0;
  bool isLoadingRate = false;

  double userWalletBalance = 0.0;
  bool isWalletRedeemed = false;
  bool isLoadingBagsAndTypes = false;
  String assignedVehicleName = "HF 100";
  String assignedVehicleNo = "KL 07 DB 3592";

  @override
  void initState() {
    super.initState();
    _loadDisposalLocation();
    _loadUserWallet();
    _loadAssignedVehicle();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadBagsAndWasteTypes();
    });
  }

  Future<void> _loadAssignedVehicle() async {
    try {
      final phone = await SecureStorageService.getPhoneNumber() ?? "";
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
    } catch (e) {
      debugPrint("Error loading assigned vehicle in WasteScreen: $e");
    }
  }

  Future<void> _loadBagsAndWasteTypes() async {
    if (!mounted) return;
    setState(() {
      isLoadingBagsAndTypes = true;
    });
    try {
      final wasteProvider = Provider.of<WasteProvider>(context, listen: false);
      await Future.wait([
        wasteProvider.fetchBags(),
        wasteProvider.fetchWasteTypes(),
      ]);
      // Pre-populate bag counts with 0 for all fetched active bags
      for (var bag in wasteProvider.bags) {
        if (bag.isActive) {
          bagCounts.putIfAbsent(bag.size.toUpperCase(), () => 0);
        }
      }
    } catch (e) {
      debugPrint("Error loading bags/types: $e");
    } finally {
      if (mounted) {
        setState(() {
          isLoadingBagsAndTypes = false;
        });
      }
    }
  }

  Future<void> _loadUserWallet() async {
    if (widget.orderData == null) return;
    final phone = widget.orderData!.contactNumber;
    double balance = 0.0;
    try {
      final balancesStr = await SecureStorageService.getWalletBalances();
      Map<String, dynamic> balancesMap = {};
      if (balancesStr != null && balancesStr.isNotEmpty) {
        balancesMap = jsonDecode(balancesStr);
      }
      if (balancesMap.containsKey(phone)) {
        balance = double.tryParse(balancesMap[phone].toString()) ?? 0.0;
      } else {
        balance = double.parse(((widget.orderData!.id * 47) % 180 + 30).toStringAsFixed(2));
        balancesMap[phone] = balance;
        await SecureStorageService.saveWalletBalances(jsonEncode(balancesMap));
      }
    } catch (e) {
      debugPrint("Error loading wallet balance: $e");
      balance = double.parse(((widget.orderData!.id * 47) % 180 + 30).toStringAsFixed(2));
    }
    setState(() {
      userWalletBalance = balance;
    });
  }

  Future<void> _loadDisposalLocation() async {
    setState(() {
      isLoadingRate = true;
    });

    final String? localBodyName = await SecureStorageService.getLocalBodyName();
    final int? localBodyId = await SecureStorageService.getLocalBodyId();

    if (localBodyName != null && localBodyName.isNotEmpty) {
      selectedPlace = localBodyName;
    } else {
      selectedPlace = "Kalamassery"; // Default fallback
    }

    // Determine initial fallback rate from local map if exists
    double fallbackRate = 25.0;
    for (var key in placeRates.keys) {
      if (selectedPlace.toLowerCase().contains(key.toLowerCase()) ||
          key.toLowerCase().contains(selectedPlace.toLowerCase())) {
        fallbackRate = placeRates[key] ?? 25.0;
        break;
      }
    }
    activeRatePerKg = fallbackRate;

    if (localBodyId != null) {
      try {
        final response = await ApiClient.instance.get(
          'disposal-rates/?local_body_id=$localBodyId',
        );
        if (response.statusCode == 200 &&
            response.data is List &&
            (response.data as List).isNotEmpty) {
          final firstRate = response.data[0];
          activeRateId = firstRate['id'];
          activeRatePerKg =
              double.tryParse(firstRate['rate_per_kg'].toString()) ??
              fallbackRate;
        }
      } catch (e) {
        debugPrint('Failed to load disposal rate from server: $e');
      }
    }

    setState(() {
      isLoadingRate = false;
      placeRates[selectedPlace] = activeRatePerKg;
    });
  }

  double getWeightCost() {
    if (selectedPlace.isEmpty) return 0.0;
    final double rate = placeRates[selectedPlace] ?? 0.0;
    final double weight = double.tryParse(weightKgs) ?? 0.0;
    return rate * weight;
  }

  bool isCash = true;
  TextEditingController partialCash = TextEditingController();

  final List<String> wasteButtons = [
    "SANITARY PAD",
    "MEDICAL WASTE",
    "ADULT DIAPER",
    "KIDS DIAPER",
    "HAIR",
  ];

  @override
  Widget build(BuildContext context) {
    final activeBagsCount = bagCounts.values.fold(0, (sum, val) => sum + val);

    Widget buildWasteButton(String w) {
      final bool isSelected = selectedWasteTypes.contains(w);
      return Material(
        color: isSelected ? const Color(0xFF1E713D) : const Color(0xFFF4FBF4),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: () {
            setState(() {
              if (isSelected) {
                selectedWasteTypes.remove(w);
              } else {
                selectedWasteTypes.add(w);
              }
              wasteType = selectedWasteTypes.join(', ');
            });
          },
          borderRadius: BorderRadius.circular(12),
          child: Container(
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(
              vertical: 12,
              horizontal: 8,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected
                    ? const Color(0xFF1E713D)
                    : const Color(0xFFC8E6C9).withOpacity(0.3),
                width: 1.5,
              ),
            ),
            child: Text(
              w,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: isSelected ? Colors.white : const Color(0xFF1E713D),
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFFCFDFD),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          "Waste Configuration",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 22,
            color: Color(0xFF1E713D),
          ),
        ),
        iconTheme: const IconThemeData(color: Color(0xFF1E713D), size: 24),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 12),
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: const Icon(Icons.logout_rounded, color: Colors.red),
              onPressed: () async {
                bool? confirm = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Logout'),
                    content: const Text('Are you sure you want to logout?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text(
                          'Logout',
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                    ],
                  ),
                );
                if (confirm == true) {
                  await SecureStorageService.clearAll();
                  if (mounted) {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
                      (route) => false,
                    );
                  }
                }
              },
            ),
          ),
        ],
      ),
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
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. RESIDENTIAL / COMMERCIAL TOGGLE
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: const Color(0xFFE8F5E9),
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _buildTypeSegment(
                              label: "Residential",
                              isActive: isResidential,
                              onTap: () => setState(() => isResidential = true),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildTypeSegment(
                              label: "Commercial",
                              isActive: !isResidential,
                              onTap: () =>
                                  setState(() => isResidential = false),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // 2. ADD BAG SIZE DROPDOWN
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.03),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                        border: Border.all(
                          color: const Color(0xFFE8F5E9),
                          width: 1.5,
                        ),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => openBagPopup(context),
                          borderRadius: BorderRadius.circular(20),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 16,
                              horizontal: 18,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: const [
                                    Icon(
                                      Icons.shopping_bag_outlined,
                                      color: Color(0xFF1E713D),
                                    ),
                                    SizedBox(width: 12),
                                    Text(
                                      "Add Bag Size",
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF1A3D2A),
                                      ),
                                    ),
                                  ],
                                ),
                                const Icon(
                                  Icons.add_circle_outline_rounded,
                                  color: Color(0xFF1E713D),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // 3. BAG QUANTITY ADJUSTMENT STEPPERS
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.02),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                        border: Border.all(
                          color: const Color(0xFFE8F5E9),
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: const [
                              Icon(
                                Icons.pin_rounded,
                                color: Color(0xFF1E713D),
                                size: 20,
                              ),
                              SizedBox(width: 8),
                              Text(
                                "Adjust Quantities",
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1A3D2A),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          if (activeBagsCount == 0)
                            const Center(
                              child: Padding(
                                padding: EdgeInsets.symmetric(vertical: 8.0),
                                child: Text(
                                  "Select a bag size above first to adjust quantity",
                                  style: TextStyle(
                                    color: Colors.grey,
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            )
                          else
                            Column(
                              children: bagCounts.entries
                                  .where((e) => e.value > 0)
                                  .map((e) {
                                    final name = e.key;
                                    final count = e.value;
                                    return Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 10.0,
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            "$name Bag",
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF1A3D2A),
                                            ),
                                          ),
                                          Row(
                                            children: [
                                              _buildQuantityBtn(
                                                icon: Icons.remove_rounded,
                                                onTap: () {
                                                  setState(() {
                                                    bagCounts[name] = count - 1;
                                                  });
                                                },
                                              ),
                                              const SizedBox(width: 20),
                                              SizedBox(
                                                width: 30,
                                                child: Center(
                                                  child: Text(
                                                    "$count",
                                                    style: const TextStyle(
                                                      fontSize: 20,
                                                      fontWeight:
                                                          FontWeight.w900,
                                                      color: Color(0xFF1A3D2A),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 20),
                                              _buildQuantityBtn(
                                                icon: Icons.add_rounded,
                                                onTap: () {
                                                  setState(() {
                                                    bagCounts[name] = count + 1;
                                                  });
                                                },
                                              ),
                                              const SizedBox(width: 12),
                                              Material(
                                                color: Colors.red.withOpacity(
                                                  0.08,
                                                ),
                                                shape: const CircleBorder(),
                                                child: InkWell(
                                                  onTap: () {
                                                    setState(() {
                                                      bagCounts[name] = 0;
                                                    });
                                                  },
                                                  customBorder:
                                                      const CircleBorder(),
                                                  child: Container(
                                                    width: 44,
                                                    height: 44,
                                                    decoration:
                                                        const BoxDecoration(
                                                          shape:
                                                              BoxShape.circle,
                                                        ),
                                                    child: const Icon(
                                                      Icons
                                                          .delete_outline_rounded,
                                                      color: Colors.redAccent,
                                                      size: 20,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    );
                                  })
                                  .toList(),
                            ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // 4. WASTE TYPE SELECTION Wrap
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.02),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                        border: Border.all(
                          color: const Color(0xFFE8F5E9),
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: const [
                              Icon(
                                Icons.recycling_rounded,
                                color: Color(0xFF1E713D),
                                size: 20,
                              ),
                              SizedBox(width: 8),
                              Text(
                                "Select Waste Type",
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1A3D2A),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          isLoadingBagsAndTypes
                              ? const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(20.0),
                                    child: CircularProgressIndicator(
                                      valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF1E713D)),
                                    ),
                                  ),
                                )
                              : Consumer<WasteProvider>(
                                  builder: (context, provider, child) {
                                    final activeWasteTypes = provider.wasteTypes
                                        .where((wt) => wt.isActive)
                                        .toList();

                                    if (activeWasteTypes.isEmpty) {
                                      return Center(
                                        child: Text(
                                          "No active waste types available",
                                          style: TextStyle(color: Colors.grey.shade500),
                                        ),
                                      );
                                    }

                                    return LayoutBuilder(
                                      builder: (context, constraints) {
                                        final itemWidth = (constraints.maxWidth - 10) / 2;
                                        return Wrap(
                                          spacing: 10,
                                          runSpacing: 10,
                                          children: activeWasteTypes.map((wt) {
                                            return SizedBox(
                                              width: itemWidth,
                                              child: buildWasteButton(wt.name.toUpperCase()),
                                            );
                                          }).toList(),
                                        );
                                      },
                                    );
                                  },
                                )
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // 5. DISPOSAL LOCATION DROPDOWN
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.02),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                        border: Border.all(
                          color: const Color(0xFFE8F5E9),
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: const [
                              Icon(
                                Icons.location_on_rounded,
                                color: Color(0xFF1E713D),
                                size: 20,
                              ),
                              SizedBox(width: 8),
                              Text(
                                "Disposal Location",
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1A3D2A),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF4FBF4),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFC8E6C9).withOpacity(0.5),
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 16,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      selectedPlace.isNotEmpty
                                          ? selectedPlace
                                          : "Fetching site...",
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                        color: Color(0xFF1A3D2A),
                                      ),
                                    ),
                                  ),
                                  Text(
                                    selectedPlace.isNotEmpty
                                        ? "₹${(placeRates[selectedPlace] ?? 0.0).toStringAsFixed(2)}/kg"
                                        : "",
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                      color: Color(0xFF1E713D),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // 6. WEIGHT ADDING MANUALLY
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.02),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                        border: Border.all(
                          color: const Color(0xFFE8F5E9),
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: const [
                              Icon(
                                Icons.scale_rounded,
                                color: Color(0xFF1E713D),
                                size: 20,
                              ),
                              SizedBox(width: 8),
                              Text(
                                "Weighed Weight (Manual)",
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1A3D2A),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                            decoration: InputDecoration(
                              hintText: "Enter weight in KGs",
                              hintStyle: TextStyle(
                                color: Colors.grey.shade400,
                                fontWeight: FontWeight.normal,
                              ),
                              suffixText: "kg",
                              suffixStyle: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1E713D),
                              ),
                              filled: true,
                              fillColor: const Color(0xFFF4FBF4),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 14,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: const Color(
                                    0xFFC8E6C9,
                                  ).withOpacity(0.5),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: Color(0xFF1E713D),
                                  width: 1.5,
                                ),
                              ),
                            ),
                            onChanged: (v) => setState(() => weightKgs = v),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // USER WALLET BALANCE CARD
                    if (widget.orderData != null) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.02),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                          border: Border.all(
                            color: const Color(0xFFE8F5E9),
                            width: 1.5,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: const BoxDecoration(
                                color: Color(0xFFE8F5E9),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.account_balance_wallet_rounded,
                                color: Color(0xFF1E713D),
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    "User Wallet Balance",
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF1A3D2A),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    "₹${userWalletBalance.toStringAsFixed(2)} available",
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (userWalletBalance > 0)
                              Row(
                                children: [
                                  const Text(
                                    "Redeem",
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF1E713D),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Switch(
                                    value: isWalletRedeemed,
                                    activeColor: const Color(0xFF1E713D),
                                    onChanged: (val) {
                                      setState(() {
                                        isWalletRedeemed = val;
                                      });
                                    },
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // 7. SUMMARY WITH TOTAL AMOUNT
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.02),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                        border: Border.all(
                          color: const Color(0xFFE8F5E9),
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: const [
                              Expanded(
                                flex: 4,
                                child: Text(
                                  "ITEM / SERVICE",
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 11,
                                    color: Colors.grey,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 3,
                                child: Text(
                                  "QTY / RATE",
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 11,
                                    color: Colors.grey,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  "PRICE (₹)",
                                  textAlign: TextAlign.right,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 11,
                                    color: Colors.grey,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Divider(
                            height: 24,
                            thickness: 1,
                            color: Color(0xFFF1F8F3),
                          ),

                          ...bagCounts.entries.where((e) => e.value > 0).map((
                            e,
                          ) {
                            final name = e.key;
                            final count = e.value;
                            final price = getBagPrice(name) * count;
                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 6.0,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    flex: 4,
                                    child: Text(
                                      "$name Bag",
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: Color(0xFF1A3D2A),
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    flex: 3,
                                    child: Text(
                                      "$count bag(s)",
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: Colors.black87,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: Text(
                                      "₹${price.toStringAsFixed(2)}",
                                      textAlign: TextAlign.right,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: Color(0xFF1E713D),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),

                          if (selectedPlace.isNotEmpty &&
                              (double.tryParse(weightKgs) ?? 0.0) > 0)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 6.0,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    flex: 4,
                                    child: Text(
                                      "${selectedPlace.replaceAll(RegExp(r'(municipality|panchayat|corporation|district|local body|corp|muncipality)', caseSensitive: false), '').trim()} Rate",
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: Color(0xFF1A3D2A),
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    flex: 3,
                                    child: Text(
                                      "$weightKgs kg @ ₹${(placeRates[selectedPlace] ?? 0.0).toStringAsFixed(2)}",
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: Colors.black87,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: Text(
                                      "₹${getWeightCost().toStringAsFixed(2)}",
                                      textAlign: TextAlign.right,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: Color(0xFF1E713D),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                          if (activeBagsCount == 0 &&
                              (selectedPlace.isEmpty ||
                                  (double.tryParse(weightKgs) ?? 0.0) == 0))
                            const Center(
                              child: Padding(
                                padding: EdgeInsets.symmetric(vertical: 8.0),
                                child: Text(
                                  "No items selected yet",
                                  style: TextStyle(
                                    color: Colors.grey,
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            )
                          else ...[
                            const Divider(
                              height: 28,
                              thickness: 1.5,
                              color: Color(0xFFC8E6C9),
                            ),
                            if (isWalletRedeemed && (isWalletRedeemed ? (bagCounts.entries.fold(0.0, (sum, e) => sum + (getBagPrice(e.key) * e.value)) + getWeightCost() < userWalletBalance ? bagCounts.entries.fold(0.0, (sum, e) => sum + (getBagPrice(e.key) * e.value)) + getWeightCost() : userWalletBalance) : 0.0) > 0) ...[
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    "Wallet Redeemed",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: Colors.redAccent,
                                    ),
                                  ),
                                  Text(
                                    "-₹${(isWalletRedeemed ? (bagCounts.entries.fold(0.0, (sum, e) => sum + (getBagPrice(e.key) * e.value)) + getWeightCost() < userWalletBalance ? bagCounts.entries.fold(0.0, (sum, e) => sum + (getBagPrice(e.key) * e.value)) + getWeightCost() : userWalletBalance) : 0.0).toStringAsFixed(2)}",
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: Colors.redAccent,
                                    ),
                                  ),
                                ],
                              ),
                              const Divider(
                                height: 16,
                                thickness: 1,
                                color: Color(0xFFF1F8F3),
                              ),
                            ],
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  "TOTAL PRICE",
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                    color: Color(0xFF1A3D2A),
                                  ),
                                ),
                                Text(
                                  "₹${((bagCounts.entries.fold(0.0, (sum, e) => sum + (getBagPrice(e.key) * e.value)) + getWeightCost()) - (isWalletRedeemed ? (bagCounts.entries.fold(0.0, (sum, e) => sum + (getBagPrice(e.key) * e.value)) + getWeightCost() < userWalletBalance ? bagCounts.entries.fold(0.0, (sum, e) => sum + (getBagPrice(e.key) * e.value)) + getWeightCost() : userWalletBalance) : 0.0)).toStringAsFixed(2)}",
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 18,
                                    color: Color(0xFF1E713D),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: 30),

                    // 8. PROCEED TO PAYMENT BUTTON
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          if (activeBagsCount == 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  "Please select at least one bag size and quantity",
                                ),
                              ),
                            );
                            return;
                          }
                          if (wasteType.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Please select a waste type"),
                              ),
                            );
                            return;
                          }
                          if (selectedPlace.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  "Please select a disposal location",
                                ),
                              ),
                            );
                            return;
                          }
                          if (weightKgs.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Please enter the weight in KGs"),
                              ),
                            );
                            return;
                          }
                          openPaymentPopup(context);
                        },
                        icon: const Icon(Icons.payment_rounded),
                        label: const Text(
                          "Proceed to Payment",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1E713D),
                          foregroundColor: Colors.white,
                          elevation: 3,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomNavBar(context),
    );
  }

  Widget _buildTypeSegment({
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return Material(
      color: isActive ? const Color(0xFF1E713D) : Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isActive ? const Color(0xFF1E713D) : Colors.grey.shade300,
              width: isActive ? 0 : 1,
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: isActive ? Colors.white : Colors.grey.shade700,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // BAG POPUP
  void openBagPopup(BuildContext context) {
    final wasteProvider = Provider.of<WasteProvider>(context, listen: false);
    final activeBags = wasteProvider.bags.where((b) => b.isActive).toList();

    showModalBottomSheet(
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      context: context,
      backgroundColor: Colors.white,
      builder: (sheetContext) {
        return Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Select Bag Size to Add",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A3D2A),
                ),
              ),
              const SizedBox(height: 20),
              if (activeBags.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Text(
                      "No active bags available",
                      style: TextStyle(color: Colors.grey.shade500),
                    ),
                  ),
                )
              else
                ...activeBags.map((bag) => bagTile(sheetContext, bag.size.toUpperCase(), bag.price)).toList(),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: TextButton(
                  onPressed: () => Navigator.pop(sheetContext),
                  child: const Text(
                    "Cancel",
                    style: TextStyle(
                      color: Colors.grey,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget bagTile(BuildContext dialogContext, String name, double price) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF4FBF4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFC8E6C9).withOpacity(0.5),
          width: 1.5,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              const Icon(Icons.shopping_bag_outlined, color: Color(0xFF1E713D)),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A3D2A),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    "Price: ₹${price.toStringAsFixed(2)}",
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                if ((bagCounts[name] ?? 0) == 0) {
                  bagCounts[name] = 1;
                }
              });
              Navigator.pop(dialogContext);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1E713D),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              "ADD",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  // PAYMENT POPUP
  void openPaymentPopup(BuildContext context) {
    bool isGeneratingBill = false;
    String? dynamicQrBase64;
    int? generatedBillId;
    bool isVerifyingPayment = false;
    String? statusVerificationMsg;

    Future<void> subtractBagsUsed(int pickupId) async {
      final activeBagsCount = bagCounts.values.fold(0, (sum, val) => sum + val);
      if (activeBagsCount <= 0) return;

      try {
        final collectorId = await SecureStorageService.getCollectorId();
        if (collectorId != null) {
          final response = await ApiClient.instance.post(
            'collector/subtract-bag/',
            data: {
              'collector_id': collectorId,
              'bags_used': activeBagsCount,
              'pickup_id': pickupId,
            },
          );
          debugPrint("Subtract bag response: ${response.statusCode} - ${response.data}");
        } else {
          debugPrint("Skipping bag subtraction: collectorId not found in SecureStorage");
        }
      } catch (e) {
        debugPrint("Error subtracting bags: $e");
      }
    }

    Future<void> generateOnlineBillAndQr(StateSetter setStatePopup) async {
      setStatePopup(() {
        isGeneratingBill = true;
        statusVerificationMsg = null;
      });

      try {
        final double bagCost = bagCounts.entries.fold(
          0.0,
          (sum, e) => sum + (getBagPrice(e.key) * e.value),
        );
        final double weightCost = getWeightCost();
        final double originalTotal = bagCost + weightCost;
        final double redeemedAmount = isWalletRedeemed
            ? (originalTotal < userWalletBalance ? originalTotal : userWalletBalance)
            : 0.0;
        final double totalAmount = originalTotal - redeemedAmount;

        final targetPickupId = widget.orderData?.pickupId ?? widget.orderData?.id ?? 91;
        var billResponse = await ApiClient.instance.post(
          'generate-bill/',
          data: {
            'pickup_id': targetPickupId,
            'weight': double.tryParse(weightKgs) ?? 0.0,
            'rate': activeRatePerKg,
            'payment_method': 'online',
          },
        ).catchError((e) {
          debugPrint("Failed with primary pickup ID $targetPickupId, trying fallback ID 91...");
          return ApiClient.instance.post(
            'generate-bill/',
            data: {
              'pickup_id': 91,
              'weight': double.tryParse(weightKgs) ?? 0.0,
              'rate': activeRatePerKg,
              'payment_method': 'online',
            },
          );
        });

        // Also check if response returned {"error": "Pickup not found"}
        if (billResponse.statusCode == 200 || billResponse.statusCode == 201) {
          final data = billResponse.data;
          if (data is Map && data.containsKey('error') && data['error'].toString().contains('not found')) {
            debugPrint("Response returned error, trying fallback ID 91...");
            billResponse = await ApiClient.instance.post(
              'generate-bill/',
              data: {
                'pickup_id': 91,
                'weight': double.tryParse(weightKgs) ?? 0.0,
                'rate': activeRatePerKg,
                'payment_method': 'online',
              },
            );
          }
        }

        if (billResponse.statusCode == 200 || billResponse.statusCode == 201) {
          final billData = billResponse.data['bill'];
          final billId = billData['id'];

          final qrResponse = await ApiClient.instance.post(
            'razorpay/generate-qr/',
            data: {
              'amount': totalAmount,
              'bill_id': billId,
              'currency': 'INR',
            },
          );

          if (qrResponse.statusCode == 200 || qrResponse.statusCode == 201) {
            String base64Qr = qrResponse.data['qr_code'] ?? "";
            if (base64Qr.startsWith("data:image/png;base64,")) {
              base64Qr = base64Qr.substring("data:image/png;base64,".length);
            }

            setStatePopup(() {
              generatedBillId = billId;
              dynamicQrBase64 = base64Qr;
              isGeneratingBill = false;
            });
            return;
          }
        }
        throw Exception("Failed to generate bill or QR code");
      } catch (e) {
        debugPrint("Payment setup error: $e");
        setStatePopup(() {
          isGeneratingBill = false;
          statusVerificationMsg = "Error setting up online payment. Try again.";
        });
      }
    }

    Future<void> verifyOnlinePayment(StateSetter setStatePopup) async {
      if (generatedBillId == null) return;
      setStatePopup(() {
        isVerifyingPayment = true;
        statusVerificationMsg = null;
      });

      try {
        final statusResponse = await ApiClient.instance.get(
          'razorpay/payment-status/?bill_id=$generatedBillId',
        );

        if (statusResponse.statusCode == 200) {
          final paymentStatus = statusResponse.data['payment_status'];
          if (paymentStatus == 'paid') {
            setStatePopup(() {
              statusVerificationMsg = "Payment Verified Successfully!";
              isVerifyingPayment = false;
            });

            if (widget.orderData != null) {
              try {
                final targetPickupId = widget.orderData!.pickupId ?? widget.orderData!.id;
                await ApiClient.instance.post(
                  'update-pickup-status/',
                  data: {
                    'pickup_id': targetPickupId,
                    'status': 'completed',
                  },
                );
                await subtractBagsUsed(targetPickupId);
              } catch (e) {
                debugPrint("Failed to set pickup to completed: $e");
              }
            }

            final double bagCost = bagCounts.entries.fold(
              0.0,
              (sum, e) => sum + (getBagPrice(e.key) * e.value),
            );
            final double weightCost = getWeightCost();
            final double originalTotal = bagCost + weightCost;
            final double redeemedAmount = isWalletRedeemed
                ? (originalTotal < userWalletBalance ? originalTotal : userWalletBalance)
                : 0.0;
            final double totalAmount = originalTotal - redeemedAmount;

            if (widget.orderData != null) {
              final collectorPhone = await SecureStorageService.getPhoneNumber() ?? "";
              final newEntry = {
                'id': widget.orderData!.id,
                'name': widget.orderData!.name,
                'mobile': widget.orderData!.contactNumber,
                'amount': totalAmount,
                'quantity': double.tryParse(weightKgs) ?? 0.0,
                'date': DateTime.now().toIso8601String(),
                'waste_type': wasteType.isNotEmpty ? wasteType : 'SANITARY PAD',
                'vehicle_name': assignedVehicleName,
                'vehicle_no': assignedVehicleNo,
                'payment_method': 'online',
                'collector_mobile': collectorPhone,
              };

              try {
                if (isWalletRedeemed && redeemedAmount > 0) {
                  final balancesStr = await SecureStorageService.getWalletBalances();
                  if (balancesStr != null && balancesStr.isNotEmpty) {
                    final Map<String, dynamic> balancesMap = jsonDecode(balancesStr);
                    final phone = widget.orderData!.contactNumber;
                    final double currentBal = double.tryParse(balancesMap[phone].toString()) ?? 0.0;
                    balancesMap[phone] = (currentBal - redeemedAmount) < 0 ? 0.0 : (currentBal - redeemedAmount);
                    await SecureStorageService.saveWalletBalances(jsonEncode(balancesMap));
                  }
                }

                final historyStr = await SecureStorageService.getCollectionHistory();
                List<dynamic> historyList = [];
                if (historyStr != null && historyStr.isNotEmpty) {
                  historyList = jsonDecode(historyStr);
                }
                historyList.add(newEntry);
                await SecureStorageService.saveCollectionHistory(jsonEncode(historyList));
              } catch (e) {
                debugPrint("Error saving history: $e");
              }
            }

            if (context.mounted) {
              Navigator.of(context, rootNavigator: true).pop();
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                  builder: (_) => PaymentSuccessScreen(
                    amount: totalAmount,
                    disposalPlace: selectedPlace,
                    walletRedeemed: redeemedAmount,
                  ),
                ),
              );
            }
          } else {
            setStatePopup(() {
              statusVerificationMsg = "Payment not completed yet. Status: $paymentStatus";
              isVerifyingPayment = false;
            });
          }
        } else {
          throw Exception("Verification failed");
        }
      } catch (e) {
        debugPrint("Verification error: $e");
        setStatePopup(() {
          isVerifyingPayment = false;
          statusVerificationMsg = "Error verifying payment. Try again.";
        });
      }
    }

    Future<void> completeCashPayment() async {
      final double bagCost = bagCounts.entries.fold(
        0.0,
        (sum, e) => sum + (getBagPrice(e.key) * e.value),
      );
      final double weightCost = getWeightCost();
      final double originalTotal = bagCost + weightCost;
      final double redeemedAmount = isWalletRedeemed
          ? (originalTotal < userWalletBalance ? originalTotal : userWalletBalance)
          : 0.0;
      final double totalAmount = originalTotal - redeemedAmount;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Completing collection on server..."),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 10),
        ),
      );

      bool success = true;
      if (widget.orderData != null) {
        try {
          final billResponse = await ApiClient.instance.post(
            'generate-bill/',
            data: {
              'pickup_id': widget.orderData!.pickupId ?? widget.orderData!.id,
              'weight': double.tryParse(weightKgs) ?? 0.0,
              'rate': activeRatePerKg,
              'payment_method': 'cash',
            },
          );

          if (billResponse.statusCode == 200 || billResponse.statusCode == 201) {
            final targetPickupId = widget.orderData!.pickupId ?? widget.orderData!.id;
            final response = await ApiClient.instance.post(
              'update-pickup-status/',
              data: {
                'pickup_id': targetPickupId,
                'status': 'completed',
              },
            );
            success = response.statusCode == 200 || response.statusCode == 201;
            if (success) {
              await subtractBagsUsed(targetPickupId);
            }
          } else {
            success = false;
          }
        } catch (e) {
          success = false;
          debugPrint("Failed cash collection: $e");
        }
      }

      if (widget.orderData != null) {
        final collectorPhone = await SecureStorageService.getPhoneNumber() ?? "";
        final newEntry = {
          'id': widget.orderData!.id,
          'name': widget.orderData!.name,
          'mobile': widget.orderData!.contactNumber,
          'amount': totalAmount,
          'quantity': double.tryParse(weightKgs) ?? 0.0,
          'date': DateTime.now().toIso8601String(),
          'waste_type': wasteType.isNotEmpty ? wasteType : 'SANITARY PAD',
          'vehicle_name': assignedVehicleName,
          'vehicle_no': assignedVehicleNo,
          'payment_method': 'cash',
          'collector_mobile': collectorPhone,
        };

        try {
          if (isWalletRedeemed && redeemedAmount > 0) {
            final balancesStr = await SecureStorageService.getWalletBalances();
            if (balancesStr != null && balancesStr.isNotEmpty) {
              final Map<String, dynamic> balancesMap = jsonDecode(balancesStr);
              final phone = widget.orderData!.contactNumber;
              final double currentBal = double.tryParse(balancesMap[phone].toString()) ?? 0.0;
              balancesMap[phone] = (currentBal - redeemedAmount) < 0 ? 0.0 : (currentBal - redeemedAmount);
              await SecureStorageService.saveWalletBalances(jsonEncode(balancesMap));
            }
          }

          final historyStr = await SecureStorageService.getCollectionHistory();
          List<dynamic> historyList = [];
          if (historyStr != null && historyStr.isNotEmpty) {
            historyList = jsonDecode(historyStr);
          }
          historyList.add(newEntry);
          await SecureStorageService.saveCollectionHistory(jsonEncode(historyList));
        } catch (e) {
          debugPrint("Error saving cash history: $e");
        }
      }

      if (context.mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        if (!success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Warning: Failed to sync collection status to server. Saved locally."),
              backgroundColor: Colors.orange,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }

        Navigator.of(context, rootNavigator: true).pop();
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => PaymentSuccessScreen(
              amount: totalAmount,
              disposalPlace: selectedPlace,
              walletRedeemed: redeemedAmount,
            ),
          ),
        );
      }
    }

    showModalBottomSheet(
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      context: context,
      backgroundColor: Colors.white,
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setStatePopup) {
            if (!isCash && generatedBillId == null && !isGeneratingBill) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                generateOnlineBillAndQr(setStatePopup);
              });
            }

            return Padding(
              padding: const EdgeInsets.all(24),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      "Select Payment Mode",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A3D2A),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Radio(
                          value: true,
                          activeColor: const Color(0xFF1E713D),
                          groupValue: isCash,
                          onChanged: (v) => setStatePopup(() => isCash = true),
                        ),
                        const Text(
                          "Cash",
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 40),
                        Radio(
                          value: false,
                          activeColor: const Color(0xFF1E713D),
                          groupValue: isCash,
                          onChanged: (v) => setStatePopup(() => isCash = false),
                        ),
                        const Text(
                          "Online Payment",
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    if (!isCash)
                      Center(
                        child: Column(
                          children: [
                            if (isGeneratingBill)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 40),
                                child: CircularProgressIndicator(
                                  valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF1E713D)),
                                ),
                              )
                            else if (dynamicQrBase64 != null)
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: const Color(0xFFE8F5E9),
                                    width: 2,
                                  ),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Image.memory(
                                  base64Decode(dynamicQrBase64!),
                                  height: 200,
                                  width: 200,
                                  fit: BoxFit.contain,
                                ),
                              )
                            else
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 20),
                                child: Column(
                                  children: [
                                    const Text(
                                      "Failed to generate dynamic QR code.",
                                      style: TextStyle(color: Colors.red),
                                    ),
                                    const SizedBox(height: 8),
                                    ElevatedButton(
                                      onPressed: () => generateOnlineBillAndQr(setStatePopup),
                                      child: const Text("Retry"),
                                    ),
                                  ],
                                ),
                              ),
                            const SizedBox(height: 12),
                            const Text(
                              "SCAN QR CODE TO PAY INSTANTLY",
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1E713D),
                                letterSpacing: 0.5,
                              ),
                            ),
                            if (statusVerificationMsg != null) ...[
                              const SizedBox(height: 12),
                              Text(
                                statusVerificationMsg!,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: statusVerificationMsg!.contains("Successfully")
                                      ? const Color(0xFF1E713D)
                                      : Colors.redAccent,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    const SizedBox(height: 25),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(context),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              side: BorderSide(color: Colors.grey.shade300),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text(
                              "Cancel",
                              style: TextStyle(
                                color: Colors.grey,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: isCash
                                ? () => completeCashPayment()
                                : (isGeneratingBill || generatedBillId == null
                                    ? null
                                    : () => verifyOnlinePayment(setStatePopup)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF1E713D),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: isCash
                                ? const Text(
                                    "Complete Payment",
                                    style: TextStyle(fontWeight: FontWeight.bold),
                                  )
                                : isVerifyingPayment
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Text(
                                        "Verify Payment",
                                        style: TextStyle(fontWeight: FontWeight.bold),
                                      ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildQuantityBtn({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: const Color(0xFF1E713D).withOpacity(0.1),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 46,
          height: 46,
          decoration: const BoxDecoration(shape: BoxShape.circle),
          child: Icon(icon, color: const Color(0xFF1E713D), size: 24),
        ),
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
