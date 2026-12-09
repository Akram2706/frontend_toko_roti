import 'package:flutter/material.dart';

class CashierPosScreen extends StatelessWidget {
  const CashierPosScreen({super.key});

  static const Color brown = Color(0xFF75452F);
  static const Color cream = Color(0xFFF7F0E5);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        title: const Text('New Transaction'),
        backgroundColor: brown,
        foregroundColor: Colors.white,
      ),
      body: const Center(
        child: Text(
          'POS Kasir',
          style: TextStyle(
            color: brown,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
