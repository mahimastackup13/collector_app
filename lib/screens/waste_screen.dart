import 'package:flutter/material.dart';
import 'package:suchigo_collector/screens/welcome_screen.dart';
import 'package:suchigo_collector/screens/collector_screen.dart';
import 'package:suchigo_collector/services/secure_storage_serive.dart';
import 'package:suchigo_collector/screens/payment_success_screen.dart';

class WasteScreen extends StatefulWidget {
  const WasteScreen({super.key});

  @override
  State<WasteScreen> createState() => _WasteScreenState();
}

class _WasteScreenState extends State<WasteScreen> {
  Map<String, int> bagCounts = {
    "SMALL": 0,
    "MEDIUM": 0,
  };

  double getBagPrice(String name) {
    if (name == "SMALL") return 5.0;
    if (name == "MEDIUM") return 7.0;
    return 0.0;
  }

  String wasteType = "";
  bool isResidential = true;
  String weightKgs = ""; // Manual weight input

  String selectedPlace = "";
  final Map<String, double> placeRates = {
    "Aluva": 40.0,
    "Kalamassery": 37.0,
    "Corporation": 12.0,
  };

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
                        child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Logout', style: TextStyle(color: Colors.red)),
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
                              onTap: () => setState(() => isResidential = false),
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
                            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 18),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: const [
                                    Icon(Icons.shopping_bag_outlined, color: Color(0xFF1E713D)),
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
                                const Icon(Icons.add_circle_outline_rounded, color: Color(0xFF1E713D)),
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
                              Icon(Icons.pin_rounded, color: Color(0xFF1E713D), size: 20),
                              SizedBox(width: 8),
                              Text(
                                "Adjust Quantities",
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1A3D2A)),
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
                                  style: TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.bold),
                                ),
                              ),
                            )
                          else
                            Column(
                              children: bagCounts.entries.where((e) => e.value > 0).map((e) {
                                final name = e.key;
                                final count = e.value;
                                return Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 10.0),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                                                  fontWeight: FontWeight.w900,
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
                                            color: Colors.red.withOpacity(0.08),
                                            shape: const CircleBorder(),
                                            child: InkWell(
                                              onTap: () {
                                                setState(() {
                                                  bagCounts[name] = 0;
                                                });
                                              },
                                              customBorder: const CircleBorder(),
                                              child: Container(
                                                width: 44,
                                                height: 44,
                                                decoration: const BoxDecoration(shape: BoxShape.circle),
                                                child: const Icon(
                                                  Icons.delete_outline_rounded,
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
                              }).toList(),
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
                              Icon(Icons.recycling_rounded, color: Color(0xFF1E713D), size: 20),
                              SizedBox(width: 8),
                              Text(
                                "Select Waste Type",
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1A3D2A)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: wasteButtons.map((w) {
                              final bool isSelected = wasteType == w;
                              return Material(
                                color: isSelected ? const Color(0xFF1E713D) : const Color(0xFFF4FBF4),
                                borderRadius: BorderRadius.circular(12),
                                child: InkWell(
                                  onTap: () => setState(() => wasteType = w),
                                  borderRadius: BorderRadius.circular(12),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: isSelected ? const Color(0xFF1E713D) : const Color(0xFFC8E6C9).withOpacity(0.3),
                                        width: 1.5,
                                      ),
                                    ),
                                    child: Text(
                                      w,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color: isSelected ? Colors.white : const Color(0xFF1E713D),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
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
                              Icon(Icons.location_on_rounded, color: Color(0xFF1E713D), size: 20),
                              SizedBox(width: 8),
                              Text(
                                "Disposal Location",
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1A3D2A)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            value: selectedPlace.isEmpty ? null : selectedPlace,
                            decoration: InputDecoration(
                              hintText: "Select Disposal Site",
                              hintStyle: TextStyle(color: Colors.grey.shade400, fontWeight: FontWeight.normal),
                              filled: true,
                              fillColor: const Color(0xFFF4FBF4),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: const Color(0xFFC8E6C9).withOpacity(0.5)),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: Color(0xFF1E713D), width: 1.5),
                              ),
                            ),
                            icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF1E713D)),
                            items: placeRates.entries.map((e) {
                              return DropdownMenuItem<String>(
                                value: e.key,
                                child: Text(
                                  "${e.key} (₹${e.value.toStringAsFixed(0)}/kg)",
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1A3D2A)),
                                ),
                              );
                            }).toList(),
                            onChanged: (val) {
                              setState(() {
                                selectedPlace = val ?? "";
                              });
                            },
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
                              Icon(Icons.scale_rounded, color: Color(0xFF1E713D), size: 20),
                              SizedBox(width: 8),
                              Text(
                                "Weighed Weight (Manual)",
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1A3D2A)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            decoration: InputDecoration(
                              hintText: "Enter weight in KGs",
                              hintStyle: TextStyle(color: Colors.grey.shade400, fontWeight: FontWeight.normal),
                              suffixText: "kg",
                              suffixStyle: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E713D)),
                              filled: true,
                              fillColor: const Color(0xFFF4FBF4),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: const Color(0xFFC8E6C9).withOpacity(0.5)),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: Color(0xFF1E713D), width: 1.5),
                              ),
                            ),
                            onChanged: (v) => setState(() => weightKgs = v),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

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
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: const [
                              Text(
                                "ITEM / SERVICE",
                                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 11, color: Colors.grey),
                              ),
                              Text(
                                "QTY / RATE",
                                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 11, color: Colors.grey),
                              ),
                              Text(
                                "PRICE (₹)",
                                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 11, color: Colors.grey),
                              ),
                            ],
                          ),
                          const Divider(height: 24, thickness: 1, color: Color(0xFFF1F8F3)),
                          
                          ...bagCounts.entries.where((e) => e.value > 0).map((e) {
                            final name = e.key;
                            final count = e.value;
                            final price = getBagPrice(name) * count;
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6.0),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    "$name Bag",
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1A3D2A)),
                                  ),
                                  Text(
                                    "$count bag(s)",
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87),
                                  ),
                                  Text(
                                    "₹${price.toStringAsFixed(2)}",
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1E713D)),
                                  ),
                                ],
                              ),
                            );
                          }),

                          if (selectedPlace.isNotEmpty && (double.tryParse(weightKgs) ?? 0.0) > 0)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6.0),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    "$selectedPlace Rate",
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1A3D2A)),
                                  ),
                                  Text(
                                    "$weightKgs kg @ ₹${placeRates[selectedPlace]!.toStringAsFixed(0)}",
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87),
                                  ),
                                  Text(
                                    "₹${getWeightCost().toStringAsFixed(2)}",
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1E713D)),
                                  ),
                                ],
                              ),
                            ),

                          if (activeBagsCount == 0 && (selectedPlace.isEmpty || (double.tryParse(weightKgs) ?? 0.0) == 0))
                            const Center(
                              child: Padding(
                                padding: EdgeInsets.symmetric(vertical: 8.0),
                                child: Text(
                                  "No items selected yet",
                                  style: TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.bold),
                                ),
                              ),
                            )
                          else ...[
                            const Divider(height: 28, thickness: 1.5, color: Color(0xFFC8E6C9)),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  "TOTAL PRICE",
                                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Color(0xFF1A3D2A)),
                                ),
                                Text(
                                  "₹${(bagCounts.entries.fold(0.0, (sum, e) => sum + (getBagPrice(e.key) * e.value)) + getWeightCost()).toStringAsFixed(2)}",
                                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Color(0xFF1E713D)),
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
                              const SnackBar(content: Text("Please select at least one bag size and quantity")),
                            );
                            return;
                          }
                          if (wasteType.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text("Please select a waste type")),
                            );
                            return;
                          }
                          if (selectedPlace.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text("Please select a disposal location")),
                            );
                            return;
                          }
                          if (weightKgs.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text("Please enter the weight in KGs")),
                            );
                            return;
                          }
                          openPaymentPopup(context);
                        },
                        icon: const Icon(Icons.payment_rounded),
                        label: const Text(
                          "Proceed to Payment",
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 0.5),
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

  // BAG POPUP — kept only SMALL (₹5) and MEDIUM (₹7)
  void openBagPopup(BuildContext context) {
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
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A3D2A)),
              ),
              const SizedBox(height: 20),
              bagTile(sheetContext, "SMALL", 5.00),
              bagTile(sheetContext, "MEDIUM", 7.00),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: TextButton(
                  onPressed: () => Navigator.pop(sheetContext),
                  child: const Text(
                    "Cancel",
                    style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold, fontSize: 16),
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
        border: Border.all(color: const Color(0xFFC8E6C9).withOpacity(0.5), width: 1.5),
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
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1A3D2A)),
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
                if (bagCounts[name] == 0) {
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
            child: const Text("ADD", style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  // PAYMENT POPUP
  void openPaymentPopup(BuildContext context) {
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
                        const Text("Cash", style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                        const SizedBox(width: 40),
                        Radio(
                          value: false,
                          activeColor: const Color(0xFF1E713D),
                          groupValue: isCash,
                          onChanged: (v) => setStatePopup(() => isCash = false),
                        ),
                        const Text("Online Payment", style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // QR CODE WHEN ONLINE
                    if (!isCash)
                      Center(
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                border: Border.all(color: const Color(0xFFE8F5E9), width: 2),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Image.asset(
                                "assets/images/Qrcodes.png",
                                height: 200,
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
                              style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              final double bagCost = bagCounts.entries.fold(0.0, (sum, e) => sum + (getBagPrice(e.key) * e.value));
                              final double weightCost = getWeightCost();
                              final double totalAmount = bagCost + weightCost;

                              Navigator.of(context, rootNavigator: true).pop(); // close bottom sheet
                              Future.delayed(
                                const Duration(milliseconds: 100),
                                () {
                                  Navigator.of(context).pushReplacement(
                                    MaterialPageRoute(
                                      builder: (_) => PaymentSuccessScreen(
                                        amount: totalAmount,
                                        disposalPlace: selectedPlace,
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF1E713D),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text(
                              "Complete Payment",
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
