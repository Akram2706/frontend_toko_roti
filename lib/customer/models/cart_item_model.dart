import '../../shared/models/product_model.dart';

class CartItemModel {
  final ProductModel product;
  int quantity;

  CartItemModel({required this.product, this.quantity = 1});

  double get subtotal {
    final price = double.tryParse(product.harga) ?? 0;
    return price * quantity;
  }
}
