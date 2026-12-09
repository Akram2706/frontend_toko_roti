
import 'package:flutter/material.dart';

import '../widgets/customer_navbar.dart';
import 'customer_home_screen.dart';
import 'cart_screen.dart';
import 'customer_profile_screen.dart';
import 'checkout_screen.dart';

class CustomerMainScreen extends StatefulWidget {
  const CustomerMainScreen({super.key});

  @override
  State<CustomerMainScreen> createState() =>
      _CustomerMainScreenState();
}

class _CustomerMainScreenState extends State<CustomerMainScreen> {
  int _selectedIndex = 0;

  void _changePage(int index) {
    if (index == _selectedIndex) return;

    setState(() {
      _selectedIndex = index;
    });
  }

  void _openCheckout() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const CheckoutScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F0E5),

      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _selectedIndex,
          children: [
            const CustomerHomeScreen(),

            CartScreen(
              onCheckout: _openCheckout,
            ),

            const CustomerProfileScreen(),
          ],
        ),
      ),

      bottomNavigationBar: CustomerNavBar(
        currentIndex: _selectedIndex,
        onTap: _changePage,
      ),
    );
  }
}
