import 'package:flutter/material.dart';
import 'package:suchigo_collector/services/secure_storage_serive.dart';
import 'package:suchigo_collector/services/api_client.dart';
import 'package:suchigo_collector/screens/welcome_screen.dart';
import 'package:suchigo_collector/screens/manage_bags_screen.dart';
import 'package:suchigo_collector/screens/manage_waste_types_screen.dart';
import 'package:suchigo_collector/screens/collector_history_detail_screen.dart';
import 'package:suchigo_collector/model/vehicle_model.dart';
import 'package:suchigo_collector/model/vehicle_number.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _collectors = [];
  List<Map<String, dynamic>> _filteredCollectors = [];
  bool _isLoading = true;

  double apiGrandRevenue = 0.0;
  double apiGrandQty = 0.0;
  int apiTotalCollectors = 0;

  String _selectedStatus = 'All';
  String _selectedLocalBody = 'All';
  String _sortBy = 'Default';

  @override
  void initState() {
    super.initState();
    _loadData();
    _searchController.addListener(_filterCollectors);
  }

  @override
  void dispose() {
    _searchController.removeListener(_filterCollectors);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // 1. Fetch dashboard stats
      final dashRes = await ApiClient.instance.get('admin/dashboard/');
      if (dashRes.statusCode == 200) {
        final stats = dashRes.data['statistics'];
        if (stats != null) {
          apiGrandRevenue = double.tryParse(stats['total_revenue']?.toString() ?? '0.0') ?? 0.0;
          apiTotalCollectors = int.tryParse(stats['total_collectors']?.toString() ?? '0') ?? 0;
          final List? bills = dashRes.data['recent_bills'];
          if (bills != null) {
            double qtySum = 0.0;
            for (var b in bills) {
              final w = double.tryParse(b['weight']?.toString() ?? '0.0') ?? 0.0;
              qtySum += w;
            }
            apiGrandQty = qtySum;
          }
        }
      }
    } catch (e) {
      debugPrint("Error loading admin dashboard stats: $e");
    }

    try {
      // 2. Fetch collectors list
      final collRes = await ApiClient.instance.get('admin/collectors/');
      if (collRes.statusCode == 200) {
        final List list = collRes.data;
        _collectors = list.map((item) {
          final int id = item['id'];
          final String name = item['name'] ?? item['username'] ?? 'Collector';
          final String phone = item['phone'] ?? 'N/A';
          final String vName = item['vehicle_name'] ?? '';
          final String vNo = item['vehicle_number'] ?? '';

          return {
            'id': id,
            'name': name,
            'mobile': phone,
            'status': 'On Duty', // default status
            'vehicle': vName.isNotEmpty ? "$vName ($vNo)" : 'No vehicle assigned',
            'district': 'Ernakulam',
            'localbody': 'Kochi Corporation',
            'ward': 'Ward 1',
            'total_qty': 0.0,
            'cash_collected': 0.0,
            'online_collected': 0.0,
            'total_revenue': 0.0,
            'collections_count': 0,
          };
        }).toList();
      }
    } catch (e) {
      debugPrint("Error loading collectors list: $e");
    }

    // Fallback seed if API returned empty list
    if (_collectors.isEmpty) {
      _collectors = [
        {
          'id': 1,
          'name': 'Akhil K. S.',
          'mobile': '7012432589',
          'status': 'On Duty',
          'vehicle': 'HF 100 (KL 07 DB 3592)',
          'district': 'Ernakulam',
          'localbody': 'Kalamassery Municipality',
          'ward': 'Ward 14 - HMT Area',
          'total_qty': 1320.5,
          'cash_collected': 15400.0,
          'online_collected': 10000.0,
          'total_revenue': 25400.0,
          'collections_count': 48,
        },
        {
          'id': 2,
          'name': 'Devika Madhavan',
          'mobile': '9447230491',
          'status': 'On Duty',
          'vehicle': 'TVS King (KL 07 CD 4201)',
          'district': 'Ernakulam',
          'localbody': 'Kochi Corporation',
          'ward': 'Ward 5 - Edappally',
          'total_qty': 980.2,
          'cash_collected': 10200.0,
          'online_collected': 8700.0,
          'total_revenue': 18900.0,
          'collections_count': 35,
        },
      ];
    }

    setState(() {
      _filteredCollectors = _collectors;
      _isLoading = false;
    });
  }

  Future<Map<String, dynamic>> _fetchCollectorLiveDetails(int collectorId) async {
    try {
      final response = await ApiClient.instance.get('admin/collector-history/?collector_id=$collectorId');
      if (response.statusCode == 200) {
        final data = response.data;
        final List? bills = data['bills'];
        final List? assignments = data['bag_assignments'];

        double totalQty = 0.0;
        double totalRev = 0.0;
        double cashColl = 0.0;
        double onlineColl = 0.0;

        if (bills != null) {
          for (var b in bills) {
            final w = double.tryParse(b['weight']?.toString() ?? '0.0') ?? 0.0;
            final total = double.tryParse(b['total_amount']?.toString() ?? '0.0') ?? 0.0;
            totalQty += w;
            totalRev += total;
            if (b['payment_method']?.toString().toLowerCase() == 'online') {
              onlineColl += total;
            } else {
              cashColl += total;
            }
          }
        }

        int bagCount = 0;
        if (assignments != null && assignments.isNotEmpty) {
          bagCount = assignments.fold(0, (sum, item) => sum + (item['bag_count'] as int? ?? 0));
        }

        return {
          'total_qty': totalQty,
          'total_revenue': totalRev,
          'collections_count': bills?.length ?? 0,
          'cash_collected': cashColl,
          'online_collected': onlineColl,
          'bag_count': bagCount,
        };
      }
    } catch (e) {
      debugPrint("Error fetching collector live details: $e");
    }
    return {
      'total_qty': 0.0,
      'total_revenue': 0.0,
      'collections_count': 0,
      'cash_collected': 0.0,
      'online_collected': 0.0,
      'bag_count': 0,
    };
  }

  void _showAssignBagsDialog(Map<String, dynamic> col, Map<String, dynamic> liveData, StateSetter setModalState) {
    final countController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            "Assign Bags to ${col['name']}",
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1A3D2A)),
          ),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: countController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: "Number of Bags (e.g. 50)",
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF1E713D), width: 2),
                ),
              ),
              validator: (val) {
                if (val == null || val.trim().isEmpty) return "Please enter bag count";
                final num = int.tryParse(val);
                if (num == null || num <= 0) return "Please enter a valid positive number";
                return null;
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
            ),
            ElevatedButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final count = int.parse(countController.text.trim());

                try {
                  final response = await ApiClient.instance.post(
                    'admin/assign-bags/',
                    data: {
                      'collector_id': col['id'],
                      'bag_count': count,
                    },
                  );

                  if (response.statusCode == 200 || response.statusCode == 201) {
                    if (context.mounted) {
                      setModalState(() {
                        liveData['bag_count'] = (liveData['bag_count'] ?? 0) + count;
                      });
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text("Successfully assigned $count bags to ${col['name']}"),
                          backgroundColor: const Color(0xFF1E713D),
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      );
                    }
                  }
                } catch (e) {
                  debugPrint("Error assigning bags: $e");
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text("Failed to assign bags: $e"),
                        backgroundColor: Colors.redAccent,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    );
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E713D),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                elevation: 0,
              ),
              child: const Text("Assign", style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  void _filterCollectors() {
    final query = _searchController.text.trim().toLowerCase();
    setState(() {
      List<Map<String, dynamic>> temp = List.from(_collectors);

      // Apply Search Query
      if (query.isNotEmpty) {
        temp = temp.where((e) {
          return e['name'].toString().toLowerCase().contains(query) ||
              e['localbody'].toString().toLowerCase().contains(query) ||
              e['ward'].toString().toLowerCase().contains(query) ||
              e['vehicle'].toString().toLowerCase().contains(query);
        }).toList();
      }

      // Apply Status Filter
      if (_selectedStatus != 'All') {
        temp = temp.where((e) => e['status'].toString().toLowerCase() == _selectedStatus.toLowerCase()).toList();
      }

      // Apply Local Body Filter
      if (_selectedLocalBody != 'All') {
        temp = temp.where((e) => e['localbody'].toString().toLowerCase() == _selectedLocalBody.toLowerCase()).toList();
      }

      // Apply Sorting
      if (_sortBy == 'Name (A-Z)') {
        temp.sort((a, b) => a['name'].toString().compareTo(b['name'].toString()));
      } else if (_sortBy == 'Quantity (High to Low)') {
        temp.sort((a, b) {
          final qa = double.tryParse(a['total_qty']?.toString() ?? '0.0') ?? 0.0;
          final qb = double.tryParse(b['total_qty']?.toString() ?? '0.0') ?? 0.0;
          return qb.compareTo(qa);
        });
      } else if (_sortBy == 'Revenue (High to Low)') {
        temp.sort((a, b) {
          final ra = double.tryParse(a['total_revenue']?.toString() ?? '0.0') ?? 0.0;
          final rb = double.tryParse(b['total_revenue']?.toString() ?? '0.0') ?? 0.0;
          return rb.compareTo(ra);
        });
      } else if (_sortBy == 'Pickups (High to Low)') {
        temp.sort((a, b) {
          final pa = int.tryParse(a['collections_count']?.toString() ?? '0') ?? 0;
          final pb = int.tryParse(b['collections_count']?.toString() ?? '0') ?? 0;
          return pb.compareTo(pa);
        });
      }

      _filteredCollectors = temp;
    });
  }

  @override
  Widget build(BuildContext context) {
    double computedQty = _filteredCollectors.fold(0.0, (sum, item) => sum + (double.tryParse(item['total_qty']?.toString() ?? '0.0') ?? 0.0));
    double grandCash = _filteredCollectors.fold(0.0, (sum, item) => sum + (double.tryParse(item['cash_collected']?.toString() ?? '0.0') ?? 0.0));
    double grandOnline = _filteredCollectors.fold(0.0, (sum, item) => sum + (double.tryParse(item['online_collected']?.toString() ?? '0.0') ?? 0.0));
    double computedRevenue = _filteredCollectors.fold(0.0, (sum, item) => sum + (double.tryParse(item['total_revenue']?.toString() ?? '0.0') ?? 0.0));
    
    double grandQty = apiGrandQty > 0 ? apiGrandQty : computedQty;
    double grandRevenue = apiGrandRevenue > 0 ? apiGrandRevenue : computedRevenue;
    int activeCollectors = _filteredCollectors.where((e) => e['status'] == 'On Duty').length;
    int totalCollectors = apiTotalCollectors > 0 ? apiTotalCollectors : _filteredCollectors.length;

    return Scaffold(
      backgroundColor: const Color(0xFFFCFDFD),
      body: Stack(
        children: [
          // Background Gradient matching app theme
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
          _isLoading
              ? const Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF1E713D)),
                  ),
                )
              : SafeArea(
                  child: Column(
                    children: [
                      // Header
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Admin Console",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 24,
                                    color: Color(0xFF1E713D),
                                  ),
                                ),
                                Text(
                                  "Welcome, Administrator",
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey,
                                    fontWeight: FontWeight.bold,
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
                      ),

                      // Main Content Area
                      Expanded(
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Overview Cards Grid
                              _buildOverviewGrid(
                                activeCollectors: activeCollectors,
                                totalCollectors: totalCollectors,
                                grandQty: grandQty,
                                grandRevenue: grandRevenue,
                                grandCash: grandCash,
                                grandOnline: grandOnline,
                              ),

                              _buildSystemConfigurations(),

                              // Search Box
                              _buildSearchBox(),

                              // Collectors Header
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                                child: Text(
                                  "Collectors Analytics",
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1A3D2A),
                                  ),
                                ),
                              ),

                              // Collectors List
                              _filteredCollectors.isEmpty
                                  ? Padding(
                                      padding: const EdgeInsets.only(top: 40),
                                      child: Center(
                                        child: Text(
                                          "No collectors found",
                                          style: TextStyle(color: Colors.grey.shade500, fontWeight: FontWeight.w500),
                                        ),
                                      ),
                                    )
                                  : ListView.builder(
                                      padding: const EdgeInsets.symmetric(horizontal: 16),
                                      physics: const NeverScrollableScrollPhysics(),
                                      shrinkWrap: true,
                                      itemCount: _filteredCollectors.length,
                                      itemBuilder: (context, index) {
                                        final collector = _filteredCollectors[index];
                                        return _buildCollectorAnalyticsCard(collector);
                                      },
                                    ),
                              const SizedBox(height: 24),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
        ],
      ),
    );
  }

  Widget _buildOverviewGrid({
    required int activeCollectors,
    required int totalCollectors,
    required double grandQty,
    required double grandRevenue,
    required double grandCash,
    required double grandOnline,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
        border: Border.all(color: const Color(0xFFE8F5E9), width: 1.5),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _buildMetricItem("Active Nodes", "$activeCollectors / $totalCollectors", Icons.people_outline),
              ),
              Container(height: 40, width: 1, color: Colors.grey.shade200),
              Expanded(
                child: _buildMetricItem("Total Quantity", "${grandQty.toStringAsFixed(1)} Kg", Icons.scale_outlined),
              ),
            ],
          ),
          const Divider(height: 32, thickness: 1, color: Color(0xFFF1F8F3)),
          Row(
            children: [
              Expanded(
                child: _buildMetricItem("Total Revenue", "₹${grandRevenue.toStringAsFixed(0)}", Icons.account_balance_wallet_outlined),
              ),
              Container(height: 40, width: 1, color: Colors.grey.shade200),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.money_rounded, size: 14, color: Colors.grey),
                        const SizedBox(width: 4),
                        Text(
                          "Cash: ₹${grandCash.toStringAsFixed(0)}",
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black87),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.payment_rounded, size: 14, color: Colors.grey),
                        const SizedBox(width: 4),
                        Text(
                          "Online: ₹${grandOnline.toStringAsFixed(0)}",
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black87),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricItem(String label, String value, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF1E713D), size: 24),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 11, color: Colors.grey.shade500, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1A3D2A)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActiveFilterChip(String label, VoidCallback onRemove) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F5E9),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFC8E6C9), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E713D),
            ),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: onRemove,
            child: const Icon(
              Icons.close_rounded,
              size: 14,
              color: Color(0xFF1E713D),
            ),
          ),
        ],
      ),
    );
  }

  void _showFilterBottomSheet() {
    final List<String> localBodies = ['All'];
    for (var c in _collectors) {
      final lb = c['localbody']?.toString();
      if (lb != null && lb.isNotEmpty && !localBodies.contains(lb)) {
        localBodies.add(lb);
      }
    }

    String tempStatus = _selectedStatus;
    String tempLocalBody = _selectedLocalBody;
    String tempSort = _sortBy;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 50,
                      height: 5,
                      decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2.5)),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Filter & Sort",
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1A3D2A)),
                      ),
                      TextButton(
                        onPressed: () {
                          setModalState(() {
                            tempStatus = 'All';
                            tempLocalBody = 'All';
                            tempSort = 'Default';
                          });
                        },
                        child: Text(
                          "Reset All",
                          style: TextStyle(color: Colors.red.shade600, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 20, thickness: 1),

                  const Text(
                    "Status",
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1A3D2A)),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: ['All', 'On Duty', 'Off Duty'].map((status) {
                      final isSelected = tempStatus == status;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: ChoiceChip(
                          label: Text(status),
                          selected: isSelected,
                          onSelected: (selected) {
                            if (selected) {
                              setModalState(() => tempStatus = status);
                            }
                          },
                          selectedColor: const Color(0xFFE8F5E9),
                          backgroundColor: const Color(0xFFF4FBF4),
                          labelStyle: TextStyle(
                            color: isSelected ? const Color(0xFF1E713D) : Colors.grey.shade700,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                          checkmarkColor: const Color(0xFF1E713D),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                            side: BorderSide(
                              color: isSelected ? const Color(0xFF1E713D) : const Color(0xFFC8E6C9).withOpacity(0.5),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),

                  const Text(
                    "Local Body",
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1A3D2A)),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF4FBF4),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFC8E6C9).withOpacity(0.5), width: 1.5),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: localBodies.contains(tempLocalBody) ? tempLocalBody : 'All',
                        isExpanded: true,
                        icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF1E713D)),
                        items: localBodies.map((String value) {
                          return DropdownMenuItem<String>(
                            value: value,
                            child: Text(
                              value,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF1A3D2A),
                              ),
                            ),
                          );
                        }).toList(),
                        onChanged: (newValue) {
                          if (newValue != null) {
                            setModalState(() => tempLocalBody = newValue);
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  const Text(
                    "Sort By",
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1A3D2A)),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      'Default',
                      'Name (A-Z)',
                      'Quantity (High to Low)',
                      'Revenue (High to Low)',
                      'Pickups (High to Low)'
                    ].map((sortOption) {
                      final isSelected = tempSort == sortOption;
                      return ChoiceChip(
                        label: Text(sortOption),
                        selected: isSelected,
                        onSelected: (selected) {
                          if (selected) {
                            setModalState(() => tempSort = sortOption);
                          }
                        },
                        selectedColor: const Color(0xFFE8F5E9),
                        backgroundColor: const Color(0xFFF4FBF4),
                        labelStyle: TextStyle(
                          color: isSelected ? const Color(0xFF1E713D) : Colors.grey.shade700,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                        checkmarkColor: const Color(0xFF1E713D),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                          side: BorderSide(
                            color: isSelected ? const Color(0xFF1E713D) : const Color(0xFFC8E6C9).withOpacity(0.5),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),

                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _selectedStatus = tempStatus;
                          _selectedLocalBody = tempLocalBody;
                          _sortBy = tempSort;
                          _filterCollectors();
                        });
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E713D),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                      ),
                      child: const Text(
                        "Apply Filters",
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSearchBox() {
    bool hasActiveFilters = _selectedStatus != 'All' || _selectedLocalBody != 'All' || _sortBy != 'Default';
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 52,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4FBF4),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFC8E6C9).withOpacity(0.5), width: 1.5),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.search_rounded, color: Color(0xFF1E713D)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                          decoration: const InputDecoration(
                            hintText: "Search by name, localbody, ward, vehicle...",
                            hintStyle: TextStyle(color: Colors.grey),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: _showFilterBottomSheet,
                child: Container(
                  height: 52,
                  width: 52,
                  decoration: BoxDecoration(
                    color: hasActiveFilters ? const Color(0xFF1E713D) : const Color(0xFFF4FBF4),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: hasActiveFilters ? const Color(0xFF1E713D) : const Color(0xFFC8E6C9).withOpacity(0.5),
                      width: 1.5,
                    ),
                  ),
                  child: Icon(
                    Icons.filter_list_rounded,
                    color: hasActiveFilters ? Colors.white : const Color(0xFF1E713D),
                  ),
                ),
              ),
            ],
          ),
          if (hasActiveFilters) ...[
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: [
                  if (_selectedStatus != 'All')
                    _buildActiveFilterChip("Status: $_selectedStatus", () {
                      setState(() {
                        _selectedStatus = 'All';
                        _filterCollectors();
                      });
                    }),
                  if (_selectedLocalBody != 'All')
                    _buildActiveFilterChip("Local Body: $_selectedLocalBody", () {
                      setState(() {
                        _selectedLocalBody = 'All';
                        _filterCollectors();
                      });
                    }),
                  if (_sortBy != 'Default')
                    _buildActiveFilterChip("Sort: $_sortBy", () {
                      setState(() {
                        _sortBy = 'Default';
                        _filterCollectors();
                      });
                    }),
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedStatus = 'All';
                        _selectedLocalBody = 'All';
                        _sortBy = 'Default';
                        _filterCollectors();
                      });
                    },
                    child: Padding(
                      padding: const EdgeInsets.only(left: 8.0),
                      child: Text(
                        "Clear All",
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.red.shade600,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCollectorAnalyticsCard(Map<String, dynamic> col) {
    bool isOnDuty = col['status'] == 'On Duty';
    return GestureDetector(
      onTap: () => _showCollectorDetailsBottomSheet(col),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFF1F8F3), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: const Color(0xFFE8F5E9),
                      radius: 20,
                      child: Text(
                        col['name'][0],
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E713D)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          col['name'],
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1A3D2A)),
                        ),
                        Text(
                          col['mobile'],
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                        ),
                      ],
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isOnDuty ? const Color(0xFFE8F5E9) : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    col['status'],
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: isOnDuty ? const Color(0xFF1E713D) : Colors.grey.shade600,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 24, thickness: 1, color: Color(0xFFF1F8F3)),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(child: _buildCardMetric("Quantity", "${col['total_qty']} Kg")),
                const SizedBox(width: 8),
                Expanded(child: _buildCardMetric("Revenue", "₹${col['total_revenue'].toStringAsFixed(0)}")),
                const SizedBox(width: 8),
                Expanded(child: _buildCardMetric("Pickups", "${col['collections_count']}")),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCardMetric(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 10, color: Colors.grey.shade500, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1A3D2A)),
          ),
        ),
      ],
    );
  }

  void _showCollectorDetailsBottomSheet(Map<String, dynamic> col) {
    bool isLoadingLive = true;
    Map<String, dynamic> liveData = {
      'total_qty': 0.0,
      'total_revenue': 0.0,
      'collections_count': 0,
      'cash_collected': 0.0,
      'online_collected': 0.0,
      'bag_count': 0,
    };

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            if (isLoadingLive) {
              isLoadingLive = false;
              _fetchCollectorLiveDetails(col['id']).then((result) {
                if (context.mounted) {
                  setModalState(() {
                    liveData = result;
                  });
                  setState(() {
                    final index = _collectors.indexWhere((c) => c['id'] == col['id']);
                    if (index != -1) {
                      _collectors[index]['total_qty'] = result['total_qty'];
                      _collectors[index]['total_revenue'] = result['total_revenue'];
                      _collectors[index]['collections_count'] = result['collections_count'];
                      _collectors[index]['cash_collected'] = result['cash_collected'];
                      _collectors[index]['online_collected'] = result['online_collected'];
                    }
                    _filterCollectors();
                  });
                }
              });
            }

            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 50,
                      height: 5,
                      decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2.5)),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        col['name'],
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1A3D2A)),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: col['status'] == 'On Duty' ? const Color(0xFFE8F5E9) : Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          col['status'],
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: col['status'] == 'On Duty' ? const Color(0xFF1E713D) : Colors.grey.shade600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Phone: ${col['mobile']}",
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade600, fontWeight: FontWeight.w500),
                  ),
                  const Divider(height: 32, thickness: 1),
                  const Text(
                    "Duty Coverage",
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1A3D2A)),
                  ),
                  const SizedBox(height: 8),
                  _buildCoverInfoRow(
                    "Vehicle",
                    col['vehicle'],
                    trailing: InkWell(
                      onTap: () {
                        _showAssignVehicleDialog(col, liveData['bag_count'] ?? 0);
                      },
                      child: const Icon(
                        Icons.edit_rounded,
                        color: Color(0xFF1E713D),
                        size: 16,
                      ),
                    ),
                  ),
                  _buildCoverInfoRow(
                    "Assigned Bags",
                    "${liveData['bag_count']} Bags",
                    trailing: InkWell(
                      onTap: () {
                        _showAssignBagsDialog(col, liveData, setModalState);
                      },
                      child: const Icon(
                        Icons.add_circle_outline_rounded,
                        color: Color(0xFF1E713D),
                        size: 16,
                      ),
                    ),
                  ),
                  _buildCoverInfoRow("District", col['district']),
                  _buildCoverInfoRow("Local Body", col['localbody']),
                  _buildCoverInfoRow("Ward Area", col['ward']),
                  const Divider(height: 32, thickness: 1),
                  const Text(
                    "Performance & Finance Metrics",
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1A3D2A)),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildCoverInfoBox(
                        "Total Waste",
                        "${(liveData['total_qty'] as double? ?? 0.0) > 0 ? (liveData['total_qty'] as double).toStringAsFixed(1) : col['total_qty']} Kg",
                      ),
                      _buildCoverInfoBox(
                        "Total Revenue",
                        "₹${(liveData['total_revenue'] as double? ?? 0.0) > 0 ? (liveData['total_revenue'] as double).toStringAsFixed(0) : col['total_revenue']}",
                      ),
                      _buildCoverInfoBox(
                        "Total Pickups",
                        "${(liveData['collections_count'] as int? ?? 0) > 0 ? liveData['collections_count'] : col['collections_count']}",
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildCoverInfoBox(
                        "Cash Collected",
                        "₹${(liveData['cash_collected'] as double? ?? 0.0) > 0 ? (liveData['cash_collected'] as double).toStringAsFixed(0) : col['cash_collected']}",
                      ),
                      _buildCoverInfoBox(
                        "Online Collected",
                        "₹${(liveData['online_collected'] as double? ?? 0.0) > 0 ? (liveData['online_collected'] as double).toStringAsFixed(0) : col['online_collected']}",
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CollectorHistoryDetailScreen(collector: col),
                          ),
                        );
                      },
                      icon: const Icon(Icons.history_rounded, size: 20),
                      label: const Text(
                        "View A-Z Collection History",
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E713D),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showAssignVehicleDialog(Map<String, dynamic> col, int bagCount) {
    String initialModelName = "";
    String initialPlate = "";
    final vehicleStr = col['vehicle'] ?? "";
    if (vehicleStr.contains('(') && vehicleStr.contains(')')) {
      final parts = vehicleStr.split('(');
      initialModelName = parts[0].trim();
      initialPlate = parts[1].replaceAll(')', '').trim();
    } else {
      initialModelName = vehicleStr;
    }

    List<VehicleModel> models = [];
    List<VehicleNumber> numbers = [];
    bool isLoadingModels = false;
    bool isLoadingNumbers = false;
    bool isAssigning = false;
    bool hasLoadedModels = false;
    String? errorMessage;
    VehicleModel? selectedModel;
    VehicleNumber? selectedNumber;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            if (!hasLoadedModels && !isLoadingModels && errorMessage == null) {
              hasLoadedModels = true;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _loadModelsAndNumbers(
                  setDialogState: setDialogState,
                  collectorId: col['id'],
                  bagCount: bagCount,
                  initialModelName: initialModelName,
                  initialPlate: initialPlate,
                  onModelsLoaded: (loadedModels, matchedModel) {
                    models = loadedModels;
                    selectedModel = matchedModel;
                  },
                  onNumbersLoaded: (loadedNumbers, matchedNumber) {
                    numbers = loadedNumbers;
                    selectedNumber = matchedNumber;
                  },
                  onLoadingModelsChanged: (val) => isLoadingModels = val,
                  onLoadingNumbersChanged: (val) => isLoadingNumbers = val,
                  onError: (err) => errorMessage = err,
                );
              });
            }

            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Assign Vehicle to ${col['name']}",
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Color(0xFF1A3D2A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Select an authorized vehicle model and plate number",
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: 320,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (errorMessage != null) ...[
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.red.shade200),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline_rounded, color: Colors.redAccent, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                errorMessage!,
                                style: const TextStyle(color: Colors.red, fontSize: 12),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.refresh_rounded, size: 18, color: Colors.red),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              onPressed: () {
                                setDialogState(() {
                                  errorMessage = null;
                                  models = [];
                                  numbers = [];
                                  selectedModel = null;
                                  selectedNumber = null;
                                  hasLoadedModels = false;
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    // Vehicle Model Dropdown
                    const Text(
                      "Vehicle Model",
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1A3D2A)),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<VehicleModel>(
                      value: selectedModel,
                      hint: Text(
                        isLoadingModels ? "Loading models..." : "Select Model",
                        style: const TextStyle(fontSize: 14),
                      ),
                      isExpanded: true,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.local_shipping_rounded, color: Color(0xFF1E713D)),
                        suffixIcon: isLoadingModels
                            ? const Padding(
                                padding: EdgeInsets.all(12.0),
                                child: SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF1E713D)),
                                ),
                              )
                            : null,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFF1E713D), width: 2),
                        ),
                        filled: true,
                        fillColor: Colors.grey.shade50,
                      ),
                      items: models.map((m) {
                        return DropdownMenuItem<VehicleModel>(
                          value: m,
                          child: Text(m.name, style: const TextStyle(fontSize: 14)),
                        );
                      }).toList(),
                      onChanged: isLoadingModels
                          ? null
                          : (val) {
                              if (val == null) return;
                              setDialogState(() {
                                selectedModel = val;
                                selectedNumber = null;
                                numbers = [];
                              });
                              // Fetch numbers
                              _loadNumbers(
                                setDialogState: setDialogState,
                                model: val,
                                initialPlate: initialPlate,
                                onNumbersLoaded: (loadedNumbers, matchedNumber) {
                                  numbers = loadedNumbers;
                                  selectedNumber = matchedNumber;
                                },
                                onLoadingNumbersChanged: (val) => isLoadingNumbers = val,
                                onError: (err) => errorMessage = err,
                              );
                            },
                    ),
                    const SizedBox(height: 16),
                    // License Plate Dropdown
                    const Text(
                      "License Plate",
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1A3D2A)),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<VehicleNumber>(
                      value: selectedNumber,
                      hint: Text(
                        isLoadingNumbers
                            ? "Loading numbers..."
                            : (selectedModel == null ? "Select Model First" : "Select Plate Number"),
                        style: const TextStyle(fontSize: 14),
                      ),
                      isExpanded: true,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.credit_card_rounded, color: Color(0xFF1E713D)),
                        suffixIcon: isLoadingNumbers
                            ? const Padding(
                                padding: EdgeInsets.all(12.0),
                                child: SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF1E713D)),
                                ),
                              )
                            : null,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFF1E713D), width: 2),
                        ),
                        filled: true,
                        fillColor: Colors.grey.shade50,
                      ),
                      items: numbers.map((n) {
                        return DropdownMenuItem<VehicleNumber>(
                          value: n,
                          child: Text(n.number, style: const TextStyle(fontSize: 14)),
                        );
                      }).toList(),
                      onChanged: (isLoadingNumbers || selectedModel == null)
                          ? null
                          : (val) {
                              setDialogState(() {
                                selectedNumber = val;
                              });
                            },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Cancel", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                ),
                ElevatedButton(
                  onPressed: (selectedModel == null || selectedNumber == null || isAssigning)
                      ? null
                      : () async {
                          setDialogState(() {
                            isAssigning = true;
                          });

                          final newModel = selectedModel!.name;
                          final newPlate = selectedNumber!.number;
                          final combined = "$newModel ($newPlate)";

                          try {
                            await ApiClient.instance.post(
                              'admin/assign-vehicle/',
                              data: {
                                'collector_id': col['id'],
                                'vehicle_name': newModel,
                                'vehicle_number': newPlate,
                              },
                            );

                            // Update Secure Storage
                            await SecureStorageService.saveAssignedVehicle(col['mobile'], newModel, newPlate);

                            // Update local state lists
                            setState(() {
                              col['vehicle'] = combined;
                              final index = _collectors.indexWhere((c) => c['mobile'] == col['mobile']);
                              if (index != -1) {
                                _collectors[index]['vehicle'] = combined;
                              }
                              final filteredIndex = _filteredCollectors.indexWhere((c) => c['mobile'] == col['mobile']);
                              if (filteredIndex != -1) {
                                _filteredCollectors[filteredIndex]['vehicle'] = combined;
                              }
                            });

                            if (context.mounted) {
                              Navigator.pop(context); // Pop dialog
                              Navigator.pop(context); // Pop bottom sheet to refresh and show changes
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text("Vehicle successfully assigned to ${col['name']}"),
                                  backgroundColor: const Color(0xFF1E713D),
                                  behavior: SnackBarBehavior.floating,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                              );
                            }
                          } catch (e) {
                            debugPrint("Error assigning vehicle on server: $e");
                            setDialogState(() {
                              isAssigning = false;
                              errorMessage = "Error assigning vehicle: $e";
                            });
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E713D),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    elevation: 0,
                  ),
                  child: isAssigning
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text("Assign", style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _loadModelsAndNumbers({
    required StateSetter setDialogState,
    required int collectorId,
    required int bagCount,
    required String initialModelName,
    required String initialPlate,
    required Function(List<VehicleModel>, VehicleModel?) onModelsLoaded,
    required Function(List<VehicleNumber>, VehicleNumber?) onNumbersLoaded,
    required Function(bool) onLoadingModelsChanged,
    required Function(bool) onLoadingNumbersChanged,
    required Function(String?) onError,
  }) async {
    onLoadingModelsChanged(true);
    onError(null);
    try {
      final response = await ApiClient.instance.get(
        'vehicle-models/',
        data: {
          'collector_id': collectorId,
          'bag_count': bagCount,
        },
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = response.data;
        final fetchedModels = data.map((json) => VehicleModel.fromJson(json)).toList();
        
        VehicleModel? matchedModel;
        if (initialModelName.isNotEmpty) {
          final matches = fetchedModels.where(
            (m) => m.name.toLowerCase() == initialModelName.toLowerCase(),
          );
          if (matches.isNotEmpty) {
            matchedModel = matches.first;
          } else {
            matchedModel = VehicleModel(id: -1, name: initialModelName);
            fetchedModels.insert(0, matchedModel);
          }
        }

        setDialogState(() {
          onModelsLoaded(fetchedModels, matchedModel);
          onLoadingModelsChanged(false);
        });

        if (matchedModel != null) {
          await _loadNumbers(
            setDialogState: setDialogState,
            model: matchedModel,
            initialPlate: initialPlate,
            onNumbersLoaded: onNumbersLoaded,
            onLoadingNumbersChanged: onLoadingNumbersChanged,
            onError: onError,
          );
        }
      } else {
        setDialogState(() {
          onError("Failed to load vehicle models (Status: ${response.statusCode})");
          onLoadingModelsChanged(false);
        });
      }
    } catch (e) {
      setDialogState(() {
        onError("Error loading vehicle models: $e");
        onLoadingModelsChanged(false);
      });
    }
  }

  Future<void> _loadNumbers({
    required StateSetter setDialogState,
    required VehicleModel model,
    required String initialPlate,
    required Function(List<VehicleNumber>, VehicleNumber?) onNumbersLoaded,
    required Function(bool) onLoadingNumbersChanged,
    required Function(String?) onError,
  }) async {
    if (model.id == -1) {
      setDialogState(() {
        final List<VehicleNumber> legacyNumbers = [];
        VehicleNumber? matchedNumber;
        if (initialPlate.isNotEmpty) {
          matchedNumber = VehicleNumber(id: -1, number: initialPlate, vehicleModel: -1);
          legacyNumbers.add(matchedNumber);
        }
        onNumbersLoaded(legacyNumbers, matchedNumber);
        onLoadingNumbersChanged(false);
      });
      return;
    }

    setDialogState(() {
      onLoadingNumbersChanged(true);
    });

    try {
      final response = await ApiClient.instance.get(
        'vehicle-numbers/',
        queryParameters: {
          'model_id': model.id,
        },
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = response.data;
        final fetchedNumbers = data.map((json) => VehicleNumber.fromJson(json)).toList();

        VehicleNumber? matchedNumber;
        if (initialPlate.isNotEmpty) {
          final matches = fetchedNumbers.where(
            (n) => n.number.replaceAll(' ', '').toLowerCase() == initialPlate.replaceAll(' ', '').toLowerCase(),
          );
          if (matches.isNotEmpty) {
            matchedNumber = matches.first;
          } else {
            matchedNumber = VehicleNumber(id: -1, number: initialPlate, vehicleModel: model.id);
            fetchedNumbers.insert(0, matchedNumber);
          }
        }

        setDialogState(() {
          onNumbersLoaded(fetchedNumbers, matchedNumber);
          onLoadingNumbersChanged(false);
        });
      } else {
        setDialogState(() {
          onError("Failed to load plate numbers (Status: ${response.statusCode})");
          onLoadingNumbersChanged(false);
        });
      }
    } catch (e) {
      setDialogState(() {
        onError("Error loading plate numbers: $e");
        onLoadingNumbersChanged(false);
      });
    }
  }

  Widget _buildCoverInfoRow(String label, String value, {Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 13, color: Colors.grey.shade500, fontWeight: FontWeight.bold)),
          Row(
            children: [
              Text(value, style: const TextStyle(fontSize: 13, color: Color(0xFF1A3D2A), fontWeight: FontWeight.bold)),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                trailing,
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCoverInfoBox(String label, String value) {
    return Container(
      width: MediaQuery.of(context).size.width * 0.28,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FBF9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE8F5E9), width: 1.2),
      ),
      child: Column(
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 10, color: Colors.grey.shade500, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: Color(0xFF1A3D2A), fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }

  Widget _buildSystemConfigurations() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              "System Setup",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A3D2A),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: _buildConfigCard(
                  title: "Manage Bags",
                  subtitle: "Bag sizes & rates",
                  icon: Icons.shopping_bag_outlined,
                  color: const Color(0xFFE8F5E9),
                  iconColor: const Color(0xFF1E713D),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ManageBagsScreen()),
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildConfigCard(
                  title: "Waste Types",
                  subtitle: "Configure categories",
                  icon: Icons.recycling_rounded,
                  color: const Color(0xFFE8F5E9),
                  iconColor: const Color(0xFF1E713D),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ManageWasteTypesScreen()),
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildConfigCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE8F5E9), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.01),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: Color(0xFF1A3D2A),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey.shade500,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
