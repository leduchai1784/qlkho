import 'package:flutter/material.dart';

import '../inventory/inventory_scan_screen.dart';

/// QR scan screen - reuses QrInventoryScreen for scan → find product → add transaction.
class QrScanScreen extends StatelessWidget {
  const QrScanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const InventoryScanScreen();
  }
}
