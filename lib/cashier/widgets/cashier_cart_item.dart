import 'package:flutter/material.dart';

class CashierCartItem extends StatelessWidget {
  final String name;
  final int quantity;
  final int price;
  final VoidCallback onAdd;
  final VoidCallback onRemove;
  final VoidCallback onDelete;

  const CashierCartItem({
    super.key,
    required this.name,
    required this.quantity,
    required this.price,
    required this.onAdd,
    required this.onRemove,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFFF7F0E5),
      child: ListTile(
        title: Text(name),
        subtitle: Text(
          'Rp ${(price * quantity).toString()}',
          style: const TextStyle(
            color: Color(0xFF75452F),
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: IconButton(
          onPressed: onRemove,
          icon: const Icon(Icons.remove_circle_outline),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('$quantity'),
            IconButton(
              onPressed: onAdd,
              icon: const Icon(Icons.add_circle_outline),
            ),
            IconButton(
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
      ),
    );
  }
}
