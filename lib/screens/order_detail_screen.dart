// import 'package:flutter/material.dart';
// import 'package:suchigo_app/Screens.dart/collector_screen.dart';
// import 'package:suchigo_app/Screens.dart/waste_screen.dart';

// class OrderDetailScreen extends StatefulWidget {
//   const OrderDetailScreen({super.key});

//   @override
//   State<OrderDetailScreen> createState() => _OrderDetailScreenState();
// }

// class _OrderDetailScreenState extends State<OrderDetailScreen> {
//   // 0 = Accept Order, 1 = Start Travelling, 2 = Reached Location
//   int buttonState = 0;

//   String getButtonText() {
//     if (buttonState == 0) return "Accept Order";
//     if (buttonState == 1) return "Start Travelling";
//     return "Reached Location";
//   }

//   Color getButtonColor() {
//     if (buttonState == 2) return Colors.green;
//     if (buttonState == 1) return Colors.deepOrangeAccent;
//     return Colors.blue;
//   }

//   void handleButtonTap() {
//     setState(() {
//       if (buttonState == 0) {
//         buttonState = 1; // Accept → Start travelling
//       } else if (buttonState == 1) {
//         buttonState = 2; // Start travelling → Reached location
//       } else if (buttonState == 2) {
//         // *************** NAVIGATION LOGIC ADDED ***************
//         Navigator.push(
//           context,
//           MaterialPageRoute(builder: (context) => const WasteScreen()),
//         );
//       }
//     });
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.black,
//       appBar: AppBar(
//         backgroundColor: Colors.black,
//         elevation: 0,
//         title: const Text(
//           "Update Status",
//           style: TextStyle(
//             fontWeight: FontWeight.bold,
//             fontSize: 28,
//             color: Colors.white,
//           ),
//         ),
//         iconTheme: const IconThemeData(color: Colors.white, size: 32),
//       ),

//       body: SingleChildScrollView(
//         child: Padding(
//           padding: const EdgeInsets.all(16),

//           child: Column(
//             children: [
//               // ************** TOP ORDER CARD **************
//               Container(
//                 padding: const EdgeInsets.all(18),
//                 decoration: BoxDecoration(
//                   color: Colors.white,
//                   borderRadius: BorderRadius.circular(20),
//                 ),
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     // Order ID + Status Row
//                     Row(
//                       mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                       children: [
//                         Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: const [
//                             Text(
//                               "Order ID",
//                               style: TextStyle(
//                                 color: Colors.grey,
//                                 fontSize: 13,
//                               ),
//                             ),
//                             SizedBox(height: 3),
//                             Text(
//                               "250916BIOEKM015",
//                               style: TextStyle(
//                                 fontSize: 15,
//                                 fontWeight: FontWeight.w600,
//                               ),
//                             ),
//                           ],
//                         ),

//                         Column(
//                           crossAxisAlignment: CrossAxisAlignment.end,
//                           children: [
//                             const Text(
//                               "Status",
//                               style: TextStyle(
//                                 color: Colors.grey,
//                                 fontSize: 13,
//                               ),
//                             ),
//                             const SizedBox(height: 3),
//                             Text(
//                               buttonState == 0
//                                   ? "Pending"
//                                   : buttonState == 1
//                                   ? "Accepted"
//                                   : "Reached location",
//                               style: const TextStyle(
//                                 color: Colors.blue,
//                                 fontWeight: FontWeight.w600,
//                                 fontSize: 15,
//                               ),
//                             ),
//                           ],
//                         ),
//                       ],
//                     ),

//                     const SizedBox(height: 20),

//                     // ************ CUSTOMER NAME ************
//                     const Text(
//                       "Customer Name",
//                       style: TextStyle(color: Colors.grey, fontSize: 13),
//                     ),
//                     const SizedBox(height: 4),
//                     const Text(
//                       "Mohammed",
//                       style: TextStyle(
//                         fontSize: 16,
//                         fontWeight: FontWeight.bold,
//                       ),
//                     ),

//                     const SizedBox(height: 16),

//                     // ************ ADDRESS ************
//                     const Text(
//                       "Delivery Address",
//                       style: TextStyle(color: Colors.grey, fontSize: 13),
//                     ),
//                     const SizedBox(height: 4),
//                     const Text(
//                       "Home\nTRAK 50, Thejas Nagar, Salis road",
//                       style: TextStyle(
//                         fontSize: 15,
//                         fontWeight: FontWeight.w500,
//                       ),
//                     ),

//                     const SizedBox(height: 16),

//                     // ************ LANDMARK ************
//                     const Text(
//                       "Landmark",
//                       style: TextStyle(color: Colors.grey, fontSize: 13),
//                     ),
//                     const SizedBox(height: 4),
//                     const Text(
//                       "RAJAGIRI (3)",
//                       style: TextStyle(
//                         fontSize: 15,
//                         fontWeight: FontWeight.w500,
//                       ),
//                     ),

//                     const SizedBox(height: 16),

//                     // ************ IN PROGRESS ************
//                     const Text(
//                       "In Progress By",
//                       style: TextStyle(color: Colors.grey, fontSize: 13),
//                     ),
//                     const SizedBox(height: 4),
//                     const Text(
//                       " Bio",
//                       style: TextStyle(
//                         fontSize: 15,
//                         fontWeight: FontWeight.w600,
//                       ),
//                     ),

//                     const SizedBox(height: 16),

//                     // ************ PHONE NUMBERS ************
//                     const Text(
//                       "Phone Number",
//                       style: TextStyle(color: Colors.grey, fontSize: 13),
//                     ),
//                     const SizedBox(height: 4),
//                     Row(
//                       children: const [
//                         Text(
//                           "+919567973038",
//                           style: TextStyle(
//                             fontSize: 15,
//                             fontWeight: FontWeight.w600,
//                           ),
//                         ),
//                         SizedBox(width: 6),
//                         Text("copy", style: TextStyle(color: Colors.blue)),
//                       ],
//                     ),

//                     const SizedBox(height: 12),

//                     const Text(
//                       "Alternate Number",
//                       style: TextStyle(color: Colors.grey, fontSize: 13),
//                     ),
//                     const SizedBox(height: 4),
//                     Row(
//                       children: const [
//                         Text(
//                           "8590216091",
//                           style: TextStyle(
//                             fontSize: 15,
//                             fontWeight: FontWeight.w600,
//                           ),
//                         ),
//                         SizedBox(width: 6),
//                         Text("copy", style: TextStyle(color: Colors.blue)),
//                       ],
//                     ),

//                     const SizedBox(height: 20),

//                     // ************ NAVIGATE BUTTON ************
//                     SizedBox(
//                       width: double.infinity,
//                       height: 55,
//                       child: ElevatedButton.icon(
//                         onPressed: () {},
//                         icon: const Icon(Icons.location_on_outlined),
//                         label: const Text(
//                           "Navigate",
//                           style: TextStyle(fontSize: 16),
//                         ),
//                         style: ElevatedButton.styleFrom(
//                           backgroundColor: Colors.black,
//                           foregroundColor: Colors.white,
//                           shape: RoundedRectangleBorder(
//                             borderRadius: BorderRadius.circular(14),
//                           ),
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),

//               const SizedBox(height: 25),

//               // ************** BUTTONS BELOW **************
//               Column(
//                 children: [
//                   // CALL BUTTON ABOVE
//                   Align(
//                     alignment: Alignment.centerLeft,
//                     child: GestureDetector(
//                       onTap: () {
//                         print("Call clicked");
//                       },
//                       child: Container(
//                         height: 55,
//                         width: 55,
//                         decoration: BoxDecoration(
//                           color: Color(0xFF4CAF50),
//                           borderRadius: BorderRadius.circular(16),
//                         ),
//                         child: const Icon(Icons.call, color: Colors.black),
//                       ),
//                     ),
//                   ),

//                   const SizedBox(height: 15),

//                   // ****** MAIN LOGIC BUTTON (Accept → Start → Reached) ******
//                   SizedBox(
//                     width: double.infinity,
//                     height: 55,
//                     child: ElevatedButton(
//                       onPressed: handleButtonTap,
//                       style: ElevatedButton.styleFrom(
//                         backgroundColor: getButtonColor(),
//                         foregroundColor: Colors.white,
//                         shape: RoundedRectangleBorder(
//                           borderRadius: BorderRadius.circular(14),
//                         ),
//                       ),
//                       child: Text(
//                         getButtonText(),
//                         style: TextStyle(fontSize: 17),
//                       ),
//                     ),
//                   ),

//                   const SizedBox(height: 12),

//                   // Drop Order
//                   SizedBox(
//                     width: double.infinity,
//                     height: 55,
//                     child: ElevatedButton(
//                       onPressed: () {
//                         Navigator.pushReplacement(
//                           context,
//                           MaterialPageRoute(
//                             builder: (_) => const CollectorScreen(),
//                           ),
//                         );
//                       },

//                       style: ElevatedButton.styleFrom(
//                         backgroundColor: Colors.redAccent,
//                         foregroundColor: Colors.white,
//                         shape: RoundedRectangleBorder(
//                           borderRadius: BorderRadius.circular(14),
//                         ),
//                       ),
//                       child: const Text(
//                         "Drop Order",
//                         style: TextStyle(fontSize: 17),
//                       ),
//                     ),
//                   ),

//                   const SizedBox(height: 12),

//                   // Request Cancel
//                   SizedBox(
//                     width: double.infinity,
//                     height: 55,
//                     child: ElevatedButton(
//                       onPressed: () {
//                         Navigator.pushReplacement(
//                           context,
//                           MaterialPageRoute(
//                             builder: (_) => const CollectorScreen(),
//                           ),
//                         );
//                       },

//                       style: ElevatedButton.styleFrom(
//                         backgroundColor: Colors.redAccent,
//                         foregroundColor: Colors.white,
//                         shape: RoundedRectangleBorder(
//                           borderRadius: BorderRadius.circular(14),
//                         ),
//                       ),
//                       child: const Text(
//                         "Request Cancel",
//                         style: TextStyle(fontSize: 17),
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }

import 'package:flutter/material.dart';
import 'package:suchigo_collector/model/order_model.dart';
import 'package:suchigo_collector/screens/collector_screen.dart';
import 'package:suchigo_collector/screens/waste_screen.dart';
import 'package:suchigo_collector/screens/navigation_screen.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:suchigo_collector/services/api_client.dart';

class OrderDetailScreen extends StatefulWidget {
  final OrderModel orderData;

  const OrderDetailScreen({super.key, required this.orderData});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  int buttonState = 0;
  bool isUpdatingStatus = false;

  @override
  void initState() {
    super.initState();
    final status = widget.orderData.status.toLowerCase();
    if (status == 'accepted') {
      buttonState = 1;
    } else if (status == 'travelling' || status == 'started') {
      buttonState = 1;
    } else if (status == 'reached') {
      buttonState = 2;
    } else {
      buttonState = 0;
    }
  }

  String getButtonText() {
    if (buttonState == 0) return "Accept Order";
    if (buttonState == 1) return "Start Travelling";
    return "Reached Location";
  }

  Color getButtonColor() {
    if (buttonState == 2) return const Color(0xFF2E7D32);
    if (buttonState == 1) return const Color(0xFFEF6C00);
    return const Color(0xFF1565C0);
  }

  IconData _getButtonIcon(int state) {
    if (state == 0) return Icons.assignment_turned_in_rounded;
    if (state == 1) return Icons.directions_run_rounded;
    return Icons.check_circle_rounded;
  }

  Color _getStatusColor(int state) {
    if (state == 0) return Colors.orange.shade700;
    if (state == 1) return Colors.blue.shade700;
    return Colors.green.shade700;
  }

  String getStatusText() {
    if (buttonState == 0) return "Pending";
    if (buttonState == 1) return "Accepted";
    return "Reached location";
  }

  void handleButtonTap() async {
    if (buttonState == 2) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => WasteScreen(orderData: widget.orderData),
        ),
      );
      return;
    }

    setState(() {
      isUpdatingStatus = true;
    });

    String apiStatus = 'accepted';
    if (buttonState == 1) {
      apiStatus = 'travelling';
    }

    try {
      if (widget.orderData.pickupId != null) {
        final response = await ApiClient.instance.post(
          'update-pickup-status/',
          data: {'pickup_id': widget.orderData.pickupId, 'status': apiStatus},
        );

        if (response.statusCode == 200 || response.statusCode == 201) {
          setState(() {
            buttonState += 1;
            isUpdatingStatus = false;
          });
        } else {
          throw Exception('Server error: ${response.statusCode}');
        }
      } else {
        setState(() {
          buttonState += 1;
          isUpdatingStatus = false;
        });
      }
    } catch (e) {
      setState(() {
        isUpdatingStatus = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update status on server: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  String _sanitizePhone(String phone) =>
      phone.replaceAll(RegExp(r'[^\d+]'), '');

  Future<void> _launch(String urlString) async {
    final Uri url = Uri.parse(urlString);
    try {
      final launched = await launchUrl(
        url,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open the app for this action.'),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open the app for this action.'),
          ),
        );
      }
    }
  }

  Future<void> safelyLaunchCall(String phone) async {
    if (!widget.orderData.hasValidPhone) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No valid phone number to call.')),
      );
      return;
    }
    await _launch("tel:$phone");
  }

  Future<void> safelyLaunchNavigation(String address) async {
    if (address.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No address available to navigate to.')),
      );
      return;
    }
    final query = Uri.encodeComponent(address);
    await _launch("https://www.google.com/maps/search/?api=1&query=$query");
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.orderData;
    final fullAddress = order.fullAddress;

    return Scaffold(
      backgroundColor: const Color(0xFFFCFDFD),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          "Update Status",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 22,
            color: Color(0xFF1E713D),
          ),
        ),
        iconTheme: const IconThemeData(color: Color(0xFF1E713D), size: 24),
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
                  children: [
                    // TIMELINE / STEPPER INDICATOR
                    _buildTimeline(),

                    const SizedBox(height: 10),
                    // Navigate Button
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  NavigationScreen(order: order),
                            ),
                          );
                        },
                        icon: const Icon(Icons.explore_outlined, size: 20),
                        label: const Text(
                          "Start Navigation",
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1E713D),
                          foregroundColor: Colors.white,
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // ORDER CARD
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.03),
                            blurRadius: 16,
                            offset: const Offset(0, 8),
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
                          // Header (ID and Status Pill)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "ORDER ID",
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.grey.shade500,
                                      letterSpacing: 1.1,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    "ORD-${order.id}",
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF1A3D2A),
                                    ),
                                  ),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: _getStatusColor(
                                    buttonState,
                                  ).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  getStatusText(),
                                  style: TextStyle(
                                    color: _getStatusColor(buttonState),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Divider(
                            height: 32,
                            thickness: 1,
                            color: Color(0xFFF1F8F3),
                          ),

                          _buildDetailRow(
                            Icons.person_outline,
                            "Customer Name",
                            order.name,
                          ),
                          const SizedBox(height: 16),
                          _buildDetailRow(
                            Icons.map_outlined,
                            "Delivery Address",
                            fullAddress.isNotEmpty
                                ? fullAddress
                                : "No Address Provided",
                          ),
                          const SizedBox(height: 16),
                          _buildDetailRow(
                            Icons.tag_rounded,
                            "Landmark / Ward",
                            order.ward,
                          ),
                          const SizedBox(height: 16),
                          _buildDetailRow(
                            Icons.shopping_bag_outlined,
                            "Items / Bags",
                            "${order.itemsDescription}  •  ${order.numberOfBags} bag(s)",
                          ),
                          const SizedBox(height: 16),
                          _buildDetailRow(
                            Icons.phone_android_rounded,
                            "Phone Number",
                            order.contactNumber,
                          ),

                          const SizedBox(height: 24),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // ACTION BUTTONS
                    Column(
                      children: [
                        Row(
                          children: [
                            // WhatsApp
                            Expanded(
                              child: _buildContactButton(
                                label: "WhatsApp",
                                icon: Icons.message_rounded,
                                color: const Color(0xFF25D366),
                                onTap: () {
                                  if (!order.hasValidPhone) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'No valid phone number for WhatsApp.',
                                        ),
                                      ),
                                    );
                                    return;
                                  }
                                  _launch(
                                    "https://wa.me/${_sanitizePhone(order.contactNumber)}",
                                  );
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            // Call
                            Expanded(
                              child: _buildContactButton(
                                label: "Call Customer",
                                icon: Icons.call,
                                color: const Color(0xFF007AFF),
                                onTap: () =>
                                    safelyLaunchCall(order.contactNumber),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Main Action Button (Reached Location / accept / start travel)
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: isUpdatingStatus ? null : handleButtonTap,
                style: ElevatedButton.styleFrom(
                  backgroundColor: getButtonColor(),
                  foregroundColor: Colors.white,
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: isUpdatingStatus
                    ? const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2.5,
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _getButtonIcon(buttonState),
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            getButtonText(),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 8),

            // Reschedule & Cancel buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                TextButton.icon(
                  onPressed: () => _openRescheduleSheet(context),
                  icon: const Icon(
                    Icons.calendar_today_rounded,
                    color: Colors.orangeAccent,
                    size: 16,
                  ),
                  label: const Text(
                    "Reschedule",
                    style: TextStyle(
                      color: Colors.orangeAccent,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _openCancelSheet(context),
                  icon: const Icon(
                    Icons.cancel_outlined,
                    color: Colors.redAccent,
                    size: 16,
                  ),
                  label: const Text(
                    "Cancel",
                    style: TextStyle(
                      color: Colors.redAccent,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),

            // Home button link (simplified)
            GestureDetector(
              onTap: () {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const CollectorScreen(),
                  ),
                  (route) => false,
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.home_rounded,
                      color: Colors.grey.shade600,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      "Home",
                      style: TextStyle(
                        color: Colors.grey.shade600,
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
    );
  }

  Widget _buildTimeline() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE8F5E9), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          _buildStep(0, "Pending", Icons.schedule_rounded),
          _buildLine(0),
          _buildStep(1, "Travelling", Icons.directions_run_rounded),
          _buildLine(1),
          _buildStep(2, "Reached", Icons.location_on_rounded),
        ],
      ),
    );
  }

  Widget _buildStep(int stepIndex, String title, IconData icon) {
    final bool isActive = buttonState >= stepIndex;
    final bool isCurrent = buttonState == stepIndex;

    return Expanded(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isCurrent
                  ? const Color(0xFF1E713D)
                  : isActive
                  ? const Color(0xFFE8F5E9)
                  : Colors.grey.shade50,
              shape: BoxShape.circle,
              border: Border.all(
                color: isActive
                    ? const Color(0xFF1E713D)
                    : Colors.grey.shade300,
                width: 1.5,
              ),
            ),
            child: Icon(
              icon,
              color: isCurrent
                  ? Colors.white
                  : isActive
                  ? const Color(0xFF1E713D)
                  : Colors.grey.shade400,
              size: 20,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
              color: isActive ? const Color(0xFF1A3D2A) : Colors.grey.shade400,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLine(int currentStep) {
    final bool isPassed = buttonState > currentStep;
    return Container(
      width: 30,
      height: 2,
      margin: const EdgeInsets.only(bottom: 20),
      color: isPassed ? const Color(0xFF1E713D) : Colors.grey.shade200,
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: Colors.grey.shade400),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label.toUpperCase(),
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  color: Colors.grey.shade400,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildContactButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: color.withOpacity(0.08),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 52,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withOpacity(0.2), width: 1.5),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openRescheduleSheet(BuildContext context) {
    DateTime selectedDate = DateTime.now().add(const Duration(days: 1));
    showModalBottomSheet(
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      context: context,
      backgroundColor: Colors.white,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setStateSheet) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Reschedule Collection",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A3D2A),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    "Select a new collection date for this order:",
                    style: TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                  const SizedBox(height: 20),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: selectedDate,
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 30)),
                        builder: (context, child) {
                          return Theme(
                            data: Theme.of(context).copyWith(
                              colorScheme: const ColorScheme.light(
                                primary: Color(0xFF1E713D),
                                onPrimary: Colors.white,
                                onSurface: Color(0xFF1A3D2A),
                              ),
                            ),
                            child: child!,
                          );
                        },
                      );
                      if (picked != null) {
                        setStateSheet(() {
                          selectedDate = picked;
                        });
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF4FBF4),
                        borderRadius: BorderRadius.circular(14),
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
                              const Icon(
                                Icons.calendar_today_rounded,
                                color: Color(0xFF1E713D),
                                size: 20,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                "${selectedDate.day}/${selectedDate.month}/${selectedDate.year}",
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1A3D2A),
                                ),
                              ),
                            ],
                          ),
                          const Icon(
                            Icons.edit_calendar_rounded,
                            color: Color(0xFF1E713D),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(sheetContext);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              "Collection rescheduled to ${selectedDate.day}/${selectedDate.month}/${selectedDate.year}",
                            ),
                            backgroundColor: const Color(0xFF1E713D),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const CollectorScreen(),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E713D),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        "Confirm Reschedule",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _openCancelSheet(BuildContext context) {
    String selectedReason = "Not Available";
    showModalBottomSheet(
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      context: context,
      backgroundColor: Colors.white,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setStateSheet) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Cancel Collection",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A3D2A),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    "Please select a reason for cancellation:",
                    style: TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                  const SizedBox(height: 16),
                  _buildReasonTile(
                    title: "Not Available",
                    value: "Not Available",
                    groupValue: selectedReason,
                    onChanged: (val) {
                      setStateSheet(() {
                        selectedReason = val!;
                      });
                    },
                  ),
                  _buildReasonTile(
                    title: "Already Taken",
                    value: "Already Taken",
                    groupValue: selectedReason,
                    onChanged: (val) {
                      setStateSheet(() {
                        selectedReason = val!;
                      });
                    },
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: () async {
                        Navigator.pop(sheetContext);

                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("Cancelling collection on server..."),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );

                        try {
                          if (widget.orderData.pickupId != null) {
                            await ApiClient.instance.post(
                              'update-pickup-status/',
                              data: {
                                'pickup_id': widget.orderData.pickupId,
                                'status': 'cancelled',
                              },
                            );
                          }

                          if (context.mounted) {
                            ScaffoldMessenger.of(context).hideCurrentSnackBar();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  "Collection cancelled: $selectedReason",
                                ),
                                backgroundColor: Colors.redAccent,
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const CollectorScreen(),
                              ),
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).hideCurrentSnackBar();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text("Failed to cancel on server: $e"),
                                backgroundColor: Colors.red,
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        "Submit",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildReasonTile({
    required String title,
    required String value,
    required String groupValue,
    required ValueChanged<String?> onChanged,
  }) {
    final bool isSelected = value == groupValue;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: isSelected
            ? const Color(0xFFFFEBEE).withOpacity(0.3)
            : const Color(0xFFF5F5F5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected
              ? Colors.redAccent.withOpacity(0.5)
              : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: RadioListTile<String>(
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: isSelected
                ? const Color(0xFFC62828)
                : const Color(0xFF1A3D2A),
            fontSize: 14,
          ),
        ),
        value: value,
        activeColor: Colors.redAccent,
        groupValue: groupValue,
        onChanged: onChanged,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10),
      ),
    );
  }
}
