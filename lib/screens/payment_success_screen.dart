import 'package:flutter/material.dart';
import 'package:suchigo_collector/screens/collector_screen.dart';

class PaymentSuccessScreen extends StatefulWidget {
  final double amount;
  final String disposalPlace;
  final double walletRedeemed;

  const PaymentSuccessScreen({
    super.key,
    required this.amount,
    required this.disposalPlace,
    this.walletRedeemed = 0.0,
  });

  @override
  State<PaymentSuccessScreen> createState() => _PaymentSuccessScreenState();
}

class _PaymentSuccessScreenState extends State<PaymentSuccessScreen> with TickerProviderStateMixin {
  late AnimationController _scaleController;
  late Animation<double> _scaleAnimation;
  
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  late AnimationController _rippleController;

  @override
  void initState() {
    super.initState();

    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _scaleAnimation = CurvedAnimation(
      parent: _scaleController,
      curve: Curves.elasticOut,
    );

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(_fadeController);

    _rippleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    _scaleController.forward().then((_) {
      _fadeController.forward();
    });
  }

  @override
  void dispose() {
    _scaleController.dispose();
    _fadeController.dispose();
    _rippleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F9D58), // Google Pay Green
      body: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: _rippleController,
            builder: (context, child) {
              return Stack(
                alignment: Alignment.center,
                children: [
                  _buildRippleCircle(180 * (1.0 + _rippleController.value * 0.35), 0.25 * (1.0 - _rippleController.value)),
                  _buildRippleCircle(280 * (1.0 + _rippleController.value * 0.25), 0.15 * (1.0 - _rippleController.value)),
                ],
              );
            },
          ),

          ..._buildConfettiParticles(),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(),

                  ScaleTransition(
                    scale: _scaleAnimation,
                    child: Container(
                      width: 110,
                      height: 110,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black26,
                            blurRadius: 20,
                            offset: Offset(0, 10),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        color: Color(0xFF0F9D58),
                        size: 64,
                      ),
                    ),
                  ),

                  const SizedBox(height: 40),

                  FadeTransition(
                    opacity: _fadeAnimation,
                    child: Column(
                      children: [
                        const Text(
                          "Payment Successful",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          "AMOUNT PAID",
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.8),
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.0,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          "₹${widget.amount.toStringAsFixed(2)}",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 48,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 24),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.2),
                              width: 1.5,
                            ),
                          ),
                          child: Column(
                            children: [
                              _buildDetailRow("Disposal Site", widget.disposalPlace),
                              const Divider(height: 20, color: Colors.white24, thickness: 1),
                              if (widget.walletRedeemed > 0) ...[
                                _buildDetailRow("Wallet Redeemed", "₹${widget.walletRedeemed.toStringAsFixed(2)}"),
                                const Divider(height: 20, color: Colors.white24, thickness: 1),
                              ],
                              _buildDetailRow("Transaction Status", "Completed"),
                              const Divider(height: 20, color: Colors.white24, thickness: 1),
                              _buildDetailRow("Date & Time", _getFormattedDateTime()),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Spacer(),

                  FadeTransition(
                    opacity: _fadeAnimation,
                    child: SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute(builder: (_) => const CollectorScreen()),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF0F9D58),
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Text(
                          "DONE",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRippleCircle(double size, double opacity) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withOpacity(opacity.clamp(0.0, 1.0)),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withOpacity(0.8),
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  String _getFormattedDateTime() {
    final now = DateTime.now();
    final months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
    final monthStr = months[now.month - 1];
    final hour = now.hour > 12 ? now.hour - 12 : (now.hour == 0 ? 12 : now.hour);
    final ampm = now.hour >= 12 ? "PM" : "AM";
    final minuteStr = now.minute < 10 ? "0${now.minute}" : "${now.minute}";
    return "${now.day} $monthStr ${now.year}, $hour:$minuteStr $ampm";
  }

  List<Widget> _buildConfettiParticles() {
    final positions = [
      const Offset(-100, -220),
      const Offset(80, -260),
      const Offset(-140, -100),
      const Offset(120, -80),
      const Offset(-80, 140),
      const Offset(100, 180),
      const Offset(-120, 240),
      const Offset(60, 280),
    ];
    final colors = [
      Colors.yellow.shade300,
      Colors.blue.shade200,
      Colors.pink.shade200,
      Colors.orange.shade200,
      Colors.red.shade200,
      Colors.purple.shade200,
      Colors.teal.shade200,
      Colors.cyan.shade200,
    ];

    return List.generate(positions.length, (index) {
      return TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0.0, end: 1.0),
        duration: Duration(milliseconds: 800 + index * 100),
        curve: Curves.easeOutBack,
        builder: (context, val, child) {
          final offset = positions[index] * val;
          return Transform.translate(
            offset: offset,
            child: Opacity(
              opacity: (1.0 - val * 0.4).clamp(0.0, 1.0),
              child: Container(
                width: index.isEven ? 8 : 12,
                height: index.isEven ? 8 : 12,
                decoration: BoxDecoration(
                  shape: index % 3 == 0 ? BoxShape.rectangle : BoxShape.circle,
                  color: colors[index],
                ),
              ),
            ),
          );
        },
      );
    });
  }
}
