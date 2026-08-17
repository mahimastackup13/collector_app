import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:suchigo_collector/main.dart';
import 'package:suchigo_collector/provider/login_provider.dart';
import 'package:suchigo_collector/provider/register_provider.dart';
import 'package:suchigo_collector/provider/collector_provider.dart';
import 'package:suchigo_collector/provider/waste_provider.dart';

void main() {
  testWidgets('App loads successfully', (WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => LoginProvider()),
          ChangeNotifierProvider(create: (_) => RegisterProvider()),
          ChangeNotifierProvider(create: (_) => CollectorProvider()),
          ChangeNotifierProvider(create: (_) => WasteProvider()),
        ],
        child: const SuchiGoCollectorApp(),
      ),
    );

    // Verify MaterialApp widget is found
    expect(find.byType(MaterialApp), findsOneWidget);

    // Pump timer for splash screen transition delay
    await tester.pump(const Duration(seconds: 3));
  });
}
