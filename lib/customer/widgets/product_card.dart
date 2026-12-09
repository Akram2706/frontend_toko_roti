
import 'package:flutter/material.dart';

import '../screens/product_detail_screen.dart';
import '../services/cart_service.dart';
import '../../shared/models/product_model.dart';

class ProductCard extends StatelessWidget {
  final ProductModel product;

  const ProductCard({
    super.key,
    required this.product,
  });

  @override
  Widget build(BuildContext context) {
    const Color brown = Color(0xFF75452F);
    const Color caramel = Color(0xFFD99A52);

    final int stock = product.stok;
    final double price =
        double.tryParse(product.harga.replaceAll(',', '')) ?? 0;

    void openDetail() {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ProductDetailScreen(product: product),
        ),
      );
    }

    void addToCart() {
      final cart = CartService.instance;
      final currentQuantity = cart.quantityOf(product.id);

      if (currentQuantity >= stock) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Jumlah melebihi stok!'),
          ),
        );
        return;
      }

      cart.add(product);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Produk ditambahkan ke keranjang'),
          duration: Duration(seconds: 1),
        ),
      );
    }

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: openDetail,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.brown.withValues(alpha: 0.08),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: product.gambar.isNotEmpty
                          ? Image.network(
                              product.gambar,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Container(
                                color: const Color(0xFFF2E8DA),
                                child: const Icon(
                                  Icons.bakery_dining,
                                  size: 48,
                                  color: brown,
                                ),
                              ),
                            )
                          : Container(
                              color: const Color(0xFFF2E8DA),
                              child: const Icon(
                                Icons.bakery_dining,
                                size: 48,
                                color: brown,
                              ),
                            ),
                    ),
                    if (stock <= 0)
                      Positioned.fill(
                        child: Container(
                          color: Colors.black54,
                          alignment: Alignment.center,
                          child: const Text(
                            'STOK HABIS',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.nama,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: brown,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      'Rp ${price.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: caramel,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Stok: $stock',
                          style: TextStyle(
                            fontSize: 11,
                            color: stock > 0 ? Colors.grey[600] : Colors.red,
                          ),
                        ),

                        InkWell(
                          onTap: stock <= 0 ? null : addToCart,
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: stock > 0 ? brown : Colors.grey,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.add_shopping_cart,
                              color: Colors.white,
                              size: 17,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
