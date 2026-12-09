
import 'package:flutter/material.dart';
import 'package:circle_nav_bar/circle_nav_bar.dart';

class CustomerNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const CustomerNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  static const Color brown = Color(0xFF75452F);
  static const Color caramel = Color(0xFFD99A52);

  @override
  Widget build(BuildContext context) {
    return CircleNavBar(
      activeIcons: const [
        Icon(Icons.home_rounded, color: brown, size: 27),
        Icon(Icons.shopping_cart_rounded, color: brown, size: 27),
        Icon(Icons.person_rounded, color: brown, size: 27),
      ],

      inactiveIcons: const [
        Icon(Icons.home_outlined, color: brown, size: 24),
        Icon(Icons.shopping_cart_outlined, color: brown, size: 24),
        Icon(Icons.person_outline_rounded, color: brown, size: 24),
      ],

      color: Colors.white,
      circleColor: caramel,

      height: 65,
      circleWidth: 58,

      activeIndex: currentIndex,
      onTap: onTap,

      padding: const EdgeInsets.only(
        left: 16,
        right: 16,
        bottom: 8,
      ),

      cornerRadius: const BorderRadius.only(
        topLeft: Radius.circular(24),
        topRight: Radius.circular(24),
      ),

      shadowColor: brown,
      circleShadowColor: brown,

      elevation: 8,
    );
  }
}
