import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:suchigo_collector/services/secure_storage_serive.dart';
import 'package:suchigo_collector/screens/daily_summary_screen.dart';
import 'package:suchigo_collector/services/api_client.dart';

class CollectorHistoryDetailScreen extends StatefulWidget {
  final Map<String, dynamic> collector;

  const CollectorHistoryDetailScreen({super.key, required this.collector});

  @override
  State<CollectorHistoryDetailScreen> createState() => _CollectorHistoryDetailScreenState();
}

class _CollectorHistoryDetailScreenState extends State<CollectorHistoryDetailScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _allCollections = [];
  List<Map<String, dynamic>> _filteredCollections = [];
  bool _isLoading = true;

  double _totalQuantity = 0.0;
  double _totalRevenue = 0.0;
  double _cashCollected = 0.0;
  double _onlineCollected = 0.0;

  @override
  void initState() {
    super.initState();
    _loadHistory();
    _searchController.addListener(_filterCollections);
  }

  @override
  void dispose() {
    _searchController.removeListener(_filterCollections);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    setState(() {
      _isLoading = true;
    });

    List<Map<String, dynamic>> apiCollections = [];
    bool loadedFromApi = false;

    try {
      final response = await ApiClient.instance.get('admin/collector-history/?collector_id=${widget.collector['id']}');
      if (response.statusCode == 200) {
        final data = response.data;
        final List? bills = data['bills'];
        if (bills != null) {
          for (var bill in bills) {
            final id = bill['id'] ?? Random().nextInt(1000);
            final dateStr = bill['created_at'] != null
                ? _formatDateTime(DateTime.tryParse(bill['created_at'].toString()) ?? DateTime.now())
                : _formatDateTime(DateTime.now());

            apiCollections.add({
              'id': id,
              'schedule_code': bill['razorpay_order_id'] != null && bill['razorpay_order_id'].toString().isNotEmpty
                  ? bill['razorpay_order_id']
                  : 'BILL-$id',
              'name': bill['user_name'] ?? 'Unknown Customer',
              'mobile': bill['remarks']?.toString().isNotEmpty == true ? bill['remarks'] : 'N/A',
              'vehicle_name': widget.collector['vehicle_name'] ?? 'Truck',
              'vehicle_no': widget.collector['vehicle_number'] ?? 'KL-01-1234',
              'amount': double.tryParse(bill['total_amount']?.toString() ?? '0.0') ?? 0.0,
              'quantity': double.tryParse(bill['weight']?.toString() ?? '0.0') ?? 0.0,
              'date': dateStr,
              'waste_type': 'SANITARY WASTE',
              'payment_method': bill['payment_method'] ?? 'cash',
              'collector_mobile': widget.collector['mobile'] ?? '',
            });
          }
          loadedFromApi = true;
        }
      }
    } catch (e) {
      debugPrint("Error fetching history from API: $e");
    }

    List<Map<String, dynamic>> filtered = [];

    if (loadedFromApi) {
      filtered = apiCollections;
    } else {
      // Offline fallback: load local completed history + seed collections
      List<dynamic> localCompleted = [];
      try {
        final historyStr = await SecureStorageService.getCollectionHistory();
        if (historyStr != null && historyStr.isNotEmpty) {
          localCompleted = jsonDecode(historyStr);
        }
      } catch (e) {
        debugPrint("Error reading collection history: $e");
      }

      final seedCollections = _generateSeedData();
      List<Map<String, dynamic>> merged = List<Map<String, dynamic>>.from(seedCollections);

      for (var item in localCompleted) {
        final id = item['id'] ?? Random().nextInt(1000);
        final dateStr = item['date'] != null
            ? _formatDateTime(DateTime.tryParse(item['date'].toString()) ?? DateTime.now())
            : _formatDateTime(DateTime.now());

        final type = item['waste_type']?.toString().toUpperCase() ?? 'SANITARY PAD';
        final isScrap = type.contains('SCRAP');
        final codePrefix = isScrap ? 'SCRAP' : 'BIO';
        final scheduleCode = '${dateStr.replaceAll('-', '').replaceAll(':', '').replaceAll(' ', '').substring(2, 8)}${codePrefix}EKM$id';

        merged.add({
          'id': id,
          'schedule_code': scheduleCode,
          'name': item['name'] ?? 'Unknown',
          'mobile': item['mobile'] ?? 'N/A',
          'vehicle_name': item['vehicle_name'] ?? 'HF 100',
          'vehicle_no': item['vehicle_no'] ?? 'KL 07 DB 3592',
          'amount': double.tryParse(item['amount'].toString()) ?? 0.0,
          'quantity': double.tryParse(item['quantity'].toString()) ?? 0.0,
          'date': dateStr,
          'waste_type': type,
          'payment_method': item['payment_method'] ?? 'cash',
          'collector_mobile': item['collector_mobile'] ?? '',
        });
      }

      // Extract plate number for fallback filtering
      String plate = "";
      final vehicleStr = widget.collector['vehicle'] ?? "";
      if (vehicleStr.contains('(') && vehicleStr.contains(')')) {
        final parts = vehicleStr.split('(');
        plate = parts[1].replaceAll(')', '').trim().toUpperCase();
      } else {
        plate = vehicleStr.trim().toUpperCase();
      }

      final collectorMobile = widget.collector['mobile'] ?? "";
      final collectorName = widget.collector['name'] ?? "";

      filtered = merged.where((c) {
        final cMobile = c['collector_mobile']?.toString() ?? "";
        final cPlate = c['vehicle_no']?.toString().trim().toUpperCase() ?? "";
        final cName = c['collector_name']?.toString() ?? "";

        if (cMobile.isNotEmpty && cMobile == collectorMobile) return true;
        if (plate.isNotEmpty && cPlate == plate) return true;
        if (cName.isNotEmpty && cName.toUpperCase() == collectorName.toString().toUpperCase()) return true;
        return false;
      }).toList();
    }

    // Calculate metrics
    double totalQty = 0.0;
    double totalRev = 0.0;
    double cashColl = 0.0;
    double onlineColl = 0.0;

    for (var c in filtered) {
      totalQty += c['quantity'] ?? 0.0;
      final amt = c['amount'] ?? 0.0;
      totalRev += amt;
      if (c['payment_method']?.toString().toLowerCase() == 'online') {
        onlineColl += amt;
      } else {
        cashColl += amt;
      }
    }

    setState(() {
      _allCollections = filtered;
      _filteredCollections = filtered;
      _totalQuantity = totalQty;
      _totalRevenue = totalRev;
      _cashCollected = cashColl;
      _onlineCollected = onlineColl;
      _isLoading = false;
    });
  }

  void _filterCollections() {
    final query = _searchController.text.trim().toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredCollections = _allCollections;
      } else {
        _filteredCollections = _allCollections.where((e) {
          return e['name'].toString().toLowerCase().contains(query) ||
              e['mobile'].toString().toLowerCase().contains(query) ||
              e['waste_type'].toString().toLowerCase().contains(query) ||
              e['schedule_code'].toString().toLowerCase().contains(query);
        }).toList();
      }
    });
  }

  List<Map<String, dynamic>> _generateSeedData() {
    return [
      {
        'id': 245,
        'schedule_code': '240110BIOEKM245',
        'name': 'ABHIJITH BABU',
        'mobile': '9656023806',
        'vehicle_name': 'HF 100',
        'vehicle_no': 'KL 07 DB 3592',
        'amount': 150.00,
        'quantity': 12.50,
        'date': '2024-02-06 10:08:14',
        'waste_type': 'SANITARY PAD',
        'payment_method': 'online',
        'collector_mobile': '7012432589',
      },
      {
        'id': 246,
        'schedule_code': '240111BIOEKM246',
        'name': 'SHAHID',
        'mobile': '7012357371',
        'vehicle_name': 'HF 100',
        'vehicle_no': 'KL 07 DB 3592',
        'amount': 220.00,
        'quantity': 18.30,
        'date': '2024-02-06 09:45:10',
        'waste_type': 'MEDICAL WASTE',
        'payment_method': 'cash',
        'collector_mobile': '7012432589',
      },
      {
        'id': 247,
        'schedule_code': '240112BIOEKM247',
        'name': 'SHUHAIB',
        'mobile': '9562911871',
        'vehicle_name': 'HF 100',
        'vehicle_no': 'KL 07 DB 3592',
        'amount': 168.00,
        'quantity': 14.00,
        'date': '2024-02-06 09:21:44',
        'waste_type': 'ADULT DIAPER',
        'payment_method': 'cash',
        'collector_mobile': '7012432589',
      },
      {
        'id': 248,
        'schedule_code': '240113BIOEKM248',
        'name': 'ARJUN MS',
        'mobile': '8136906195',
        'vehicle_name': 'HF 100',
        'vehicle_no': 'KL 07 DB 3592',
        'amount': 300.00,
        'quantity': 25.00,
        'date': '2024-02-06 09:12:15',
        'waste_type': 'KIDS DIAPER',
        'payment_method': 'online',
        'collector_mobile': '7012432589',
      }
    ];
  }

  String _formatDateTime(DateTime dt) {
    final year = dt.year;
    final month = dt.month.toString().padLeft(2, '0');
    final day = dt.day.toString().padLeft(2, '0');
    final hour = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    final sec = dt.second.toString().padLeft(2, '0');
    return '$year-$month-$day $hour:$min:$sec';
  }

  @override
  Widget build(BuildContext context) {
    final collectorName = widget.collector['name'] ?? 'Collector';

    return Scaffold(
      backgroundColor: const Color(0xFFFCFDFD),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1E713D), size: 24),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "$collectorName's History",
          style: const TextStyle(
            color: Color(0xFF1E713D),
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
      ),
      body: Stack(
        children: [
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
          _isLoading
              ? const Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF1E713D)),
                  ),
                )
              : SafeArea(
                  child: Column(
                    children: [
                      // Collector overview metrics card
                      _buildCollectorSummaryCard(),

                      // Search bar
                      _buildSearchBox(),

                      // List of records
                      Expanded(
                        child: _filteredCollections.isEmpty
                            ? Center(
                                child: Text(
                                  "No collection entries logged for this collector",
                                  style: TextStyle(color: Colors.grey.shade500, fontWeight: FontWeight.w500),
                                ),
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                physics: const BouncingScrollPhysics(),
                                itemCount: _filteredCollections.length,
                                itemBuilder: (context, index) {
                                  final col = _filteredCollections[index];
                                  return _buildCollectionCard(col);
                                },
                              ),
                      ),
                    ],
                  ),
                ),
        ],
      ),
    );
  }

  Widget _buildCollectorSummaryCard() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE8F5E9), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: const Color(0xFFE8F5E9),
                radius: 22,
                child: Text(
                  widget.collector['name']?[0] ?? 'C',
                  style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E713D), fontSize: 16),
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.collector['name'] ?? 'Collector',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1A3D2A)),
                  ),
                  Text(
                    widget.collector['vehicle'] ?? 'No vehicle assigned',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade500, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ],
          ),
          const Divider(height: 24, thickness: 1, color: Color(0xFFF1F8F3)),
          Row(
            children: [
              Expanded(child: _buildMetricBox("Total Quantity", "${_totalQuantity.toStringAsFixed(1)} Kg")),
              const SizedBox(width: 8),
              Expanded(child: _buildMetricBox("Total Revenue", "₹${_totalRevenue.toStringAsFixed(0)}")),
              const SizedBox(width: 8),
              Expanded(child: _buildMetricBox("Pickups", "${_allCollections.length}")),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _buildMetricBox("Cash Collected", "₹${_cashCollected.toStringAsFixed(0)}")),
              const SizedBox(width: 8),
              Expanded(child: _buildMetricBox("Online Collected", "₹${_onlineCollected.toStringAsFixed(0)}")),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricBox(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FBF9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE8F5E9), width: 1.2),
      ),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 10, color: Colors.grey.shade500, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1A3D2A)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBox() {
    return Container(
      height: 52,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF4FBF4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFC8E6C9).withOpacity(0.5),
          width: 1.5,
        ),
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
                hintText: "Search by customer name, phone, code...",
                hintStyle: TextStyle(color: Colors.grey),
                border: InputBorder.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCollectionCard(Map<String, dynamic> col) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFFF1F8F3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          _buildCardGridRow("Schedule Code", col['schedule_code'], isBold: true, isCode: true),
          const Divider(height: 16, thickness: 1, color: Color(0xFFF1F8F3)),
          _buildCardGridRow("Customer Name", col['name']),
          _buildCardGridRow("Customer Mobile", col['mobile']),
          _buildCardGridRow("Vehicle Name", col['vehicle_name']),
          _buildCardGridRow("Vehicle No", col['vehicle_no']),
          _buildCardGridRow("Amount", "₹${col['amount'].toStringAsFixed(2)}"),
          _buildCardGridRow("Quantity", "${col['quantity'].toStringAsFixed(2)} Kg"),
          _buildCardGridRow("Payment Method", (col['payment_method'] ?? 'cash').toString().toUpperCase()),
          _buildCardGridRow("Date", col['date'], isBold: true),
        ],
      ),
    );
  }

  Widget _buildCardGridRow(String label, String value, {bool isBold = false, bool isCode = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade500,
              ),
            ),
          ),
          Expanded(
            flex: 5,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
                color: isCode 
                    ? const Color(0xFF1E713D) 
                    : (isBold ? Colors.black87 : Colors.grey.shade800),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
