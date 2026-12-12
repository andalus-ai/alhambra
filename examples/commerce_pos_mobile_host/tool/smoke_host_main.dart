import 'package:commerce_pos_mobile_host/commerce_pos_mobile_host.dart';
import 'package:flutter/material.dart';

void main() => runApp(const POSMobileHostSmokeApp());

class POSMobileHostSmokeApp extends StatefulWidget {
  const POSMobileHostSmokeApp({super.key});

  @override
  State<POSMobileHostSmokeApp> createState() => _POSMobileHostSmokeAppState();
}

class _POSMobileHostSmokeAppState extends State<POSMobileHostSmokeApp> {
  late final POSMobileHardwareComposition _composition;

  @override
  void initState() {
    super.initState();
    _composition = POSMobileHardwareComposition();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'POS mobile scanner smoke host',
        home: Scaffold(
          appBar: AppBar(title: const Text('POS mobile scanner')),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: POSMobileScannerHostView(composition: _composition),
            ),
          ),
        ),
      );
}
