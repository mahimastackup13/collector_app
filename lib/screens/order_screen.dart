import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:suchigo_collector/model/order_model.dart';
import 'package:suchigo_collector/screens/order_detail_screen.dart';
import 'package:suchigo_collector/screens/collector_screen.dart';
import 'package:suchigo_collector/services/api_client.dart';

class OrdersScreen extends StatefulWidget {
  final String? wardFilter;

  const OrdersScreen({super.key, this.wardFilter});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  final TextEditingController searchCtrl = TextEditingController();

  List<OrderModel> _allOrders = [];
  List<OrderModel> _filteredOrders = [];

  bool isLoading = true;
  String errorMessage = '';

  @override
  void initState() {
    super.initState();
    fetchOrders();
    searchCtrl.addListener(_applySearchFilter);
  }

  @override
  void dispose() {
    searchCtrl.removeListener(_applySearchFilter);
    searchCtrl.dispose();
    super.dispose();
  }

  // --- API INTEGRATION ---
  Future<void> fetchOrders() async {
    setState(() {
      isLoading = true;
      errorMessage = '';
    });

    try {
      final response = await ApiClient.instance.get('locations/');

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        final dynamic decoded = response.data;

        final List<dynamic> jsonList = decoded is List
            ? decoded
            : (decoded is Map && decoded['results'] is List)
            ? decoded['results'] as List<dynamic>
            : <dynamic>[];

        final parsedOrders = jsonList
            .whereType<Map<String, dynamic>>()
            .map((data) => OrderModel.fromJson(data))
            .toList();

        setState(() {
          _allOrders = parsedOrders;
          isLoading = false;
        });
        _applySearchFilter();
      } else {
        setState(() {
          errorMessage = 'Server error: ${response.statusCode}';
          isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        errorMessage =
            'Failed to connect to the server. Please check your internet.';
        isLoading = false;
      });
      debugPrint('API Error: $e');
    }
  }

  void _applySearchFilter() {
    final query = searchCtrl.text.trim().toLowerCase();
    setState(() {
      var results = _allOrders;

      // Filter by wardFilter if passed
      if (widget.wardFilter != null && widget.wardFilter!.isNotEmpty) {
        results = results.where((order) {
          final wName = order.ward.toLowerCase();
          final filter = widget.wardFilter!.toLowerCase();
          return wName == filter || 
                 wName.contains(filter) || 
                 filter.contains(wName);
        }).toList();
      }

      // Filter by query if typed
      if (query.isNotEmpty) {
        results = results.where((order) {
          return order.name.toLowerCase().contains(query) ||
              order.ward.toLowerCase().contains(query) ||
              order.id.toString().contains(query) ||
              order.contactNumber.toLowerCase().contains(query);
        }).toList();
      }

      _filteredOrders = results;
    });
  }

  // --- SAFE URL LAUNCHER ---
  Future<void> safelyLaunchUrl(String urlString, BuildContext context) async {
    final Uri url = Uri.parse(urlString);
    try {
      final launched = await launchUrl(
        url,
        mode: LaunchMode.externalApplication,
      );
      if (launched != true && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cannot open link or invalid data provided.'),
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cannot open link or invalid data provided.'),
          ),
        );
      }
    }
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
          // Decorative bubbles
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
                // Header Bar
                Padding(
                  padding: const EdgeInsets.only(left: 12, right: 16, top: 12, bottom: 8),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF1E713D)),
                        onPressed: () => Navigator.pop(context),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        "Active Orders",
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E713D),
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
                        // Search Box
                        Container(
                          height: 52,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF4FBF4),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: const Color(0xFFC8E6C9).withOpacity(0.5),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.search_rounded, color: Colors.grey),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  controller: searchCtrl,
                                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                                  decoration: const InputDecoration(
                                    hintText: "Search by name, ward, ID or phone...",
                                    hintStyle: TextStyle(color: Colors.grey),
                                    border: InputBorder.none,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        
                        const SizedBox(height: 20),

                        // List area
                        Expanded(
                          child: isLoading
                              ? const Center(
                                  child: CircularProgressIndicator(
                                    valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF1E713D)),
                                  ),
                                )
                              : errorMessage.isNotEmpty
                              ? Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        errorMessage,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                                      ),
                                      const SizedBox(height: 12),
                                      ElevatedButton.icon(
                                        onPressed: fetchOrders,
                                        icon: const Icon(Icons.refresh_rounded),
                                        label: const Text("Retry"),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: const Color(0xFF1E713D),
                                          foregroundColor: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : _filteredOrders.isEmpty
                              ? RefreshIndicator(
                                  color: const Color(0xFF1E713D),
                                  onRefresh: fetchOrders,
                                  child: ListView(
                                    physics: const AlwaysScrollableScrollPhysics(),
                                    children: const [
                                      SizedBox(height: 100),
                                      Center(
                                        child: Text(
                                          "No orders found",
                                          style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : RefreshIndicator(
                                  color: const Color(0xFF1E713D),
                                  onRefresh: fetchOrders,
                                  child: ListView.builder(
                                    physics: const BouncingScrollPhysics(),
                                    itemCount: _filteredOrders.length,
                                    itemBuilder: (context, index) {
                                      final order = _filteredOrders[index];
                                      return orderCard(
                                        order: order,
                                        onTapCard: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => OrderDetailScreen(
                                                orderData: order,
                                              ),
                                            ),
                                          );
                                        },
                                        context: context,
                                      );
                                    },
                                  ),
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

  Widget orderCard({
    required OrderModel order,
    required VoidCallback onTapCard,
    required BuildContext context,
  }) {
    final addressPreview = order.fullAddress.isNotEmpty
        ? order.fullAddress
        : 'No address provided';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
        border: Border.all(
          color: const Color(0xFFF1F8F3),
          width: 1.5,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTapCard,
          borderRadius: BorderRadius.circular(22),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Header Row (Name + Order ID pill)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        order.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1A3D2A),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F5E9),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        "ORD-${order.id}",
                        style: const TextStyle(
                          color: Color(0xFF1E713D),
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 14),
                
                // Details Rows with Icons
                _buildInfoDetail(Icons.phone_android_rounded, order.contactNumber),
                _buildInfoDetail(Icons.grid_view_rounded, "Ward: ${order.ward}"),
                _buildInfoDetail(Icons.map_outlined, addressPreview),
                _buildInfoDetail(
                  Icons.shopping_bag_outlined,
                  "Items: ${order.itemsDescription}  •  Bags: ${order.numberOfBags}",
                ),
                
                const SizedBox(height: 16),
                const Divider(height: 1, thickness: 1, color: Color(0xFFF1F8F3)),
                const SizedBox(height: 14),
                
                // Actions Toolbar
                Row(
                  children: [
                    // Styled Date / Label pill
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F5E9),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        "Today",
                        style: TextStyle(
                          color: Color(0xFF1E713D),
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const Spacer(),
                    
                    // Translucent circular glass buttons
                    _buildGlassActionBtn(
                      icon: Icons.message_rounded,
                      color: Colors.green.shade600,
                      onTap: () {
                        if (!order.hasValidPhone) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('No phone number provided')),
                          );
                          return;
                        }
                        safelyLaunchUrl(
                          "https://wa.me/${_sanitizePhone(order.contactNumber)}",
                          context,
                        );
                      },
                    ),
                    const SizedBox(width: 10),
                    _buildGlassActionBtn(
                      icon: Icons.location_pin,
                      color: Colors.blue.shade600,
                      onTap: () {
                        if (order.fullAddress.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('No address provided')),
                          );
                          return;
                        }
                        safelyLaunchUrl(
                          "https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(order.fullAddress)}",
                          context,
                        );
                      },
                    ),
                    const SizedBox(width: 10),
                    _buildGlassActionBtn(
                      icon: Icons.call,
                      color: Colors.teal.shade600,
                      onTap: () {
                        if (!order.hasValidPhone) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('No phone number provided')),
                          );
                          return;
                        }
                        safelyLaunchUrl("tel:${order.contactNumber}", context);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoDetail(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: Colors.grey.shade500),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGlassActionBtn({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: color.withOpacity(0.08),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 38,
          height: 38,
          decoration: const BoxDecoration(shape: BoxShape.circle),
          child: Icon(icon, color: color, size: 18),
        ),
      ),
    );
  }

  String _sanitizePhone(String phone) => phone.replaceAll(RegExp(r'[^\d]'), '');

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
