import 'package:flutter/foundation.dart';

import '../models/cart_item_model.dart';
import '../../shared/models/product_model.dart';

class CartService extends ChangeNotifier {
  CartService._();

  static final CartService instance = CartService._();

  final Map<int, CartItemModel> _items = {};

  List<CartItemModel> get items => _items.values.toList();

  int get totalItems {
    return _items.values.fold(0, (total, item) => total + item.quantity);
  }

  double get totalPrice {
    return _items.values.fold(0, (total, item) => total + item.subtotal);
  }

  int quantityOf(int productId) {
    return _items[productId]?.quantity ?? 0;
  }

  void add(ProductModel product) {
    if (_items.containsKey(product.id)) {
      _items[product.id]!.quantity++;
    } else {
      _items[product.id] = CartItemModel(product: product);
    }

    notifyListeners();
  }

  void increase(int productId) {
    if (!_items.containsKey(productId)) return;

    _items[productId]!.quantity++;
    notifyListeners();
  }

  void decrease(int productId) {
    if (!_items.containsKey(productId)) return;

    if (_items[productId]!.quantity > 1) {
      _items[productId]!.quantity--;
    } else {
      _items.remove(productId);
    }

    notifyListeners();
  }

  void remove(int productId) {
    _items.remove(productId);
    notifyListeners();
  }

  void clear() {
    _items.clear();
    notifyListeners();
  }
}
