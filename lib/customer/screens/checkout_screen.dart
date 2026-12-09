import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/cart_item_model.dart';
import '../services/cart_service.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  static const String baseUrl = 'http://localhost:5000/api';

  final CartService _cart = CartService.instance;

  bool isLoading = false;

  List<CartItemModel> get items => _cart.items;

  double get total => _cart.totalPrice;

  String formatRupiah(double value) {
    final formatted = value
        .toStringAsFixed(0)
        .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => '.');

    return 'Rp $formatted';
  }

  Map<String, dynamic> decodeBody(String body) {
    if (body.isEmpty) return {};

    try {
      final decoded = jsonDecode(body);

      if (decoded is Map<String, dynamic>) {
        return decoded;
      }

      return {'data': decoded};
    } catch (_) {
      return {};
    }
  }

  String errorMessage(Map<String, dynamic> body, String fallback) {
    final message = body['message'];

    if (message == null || message.toString().trim().isEmpty) {
      return fallback;
    }

    return message.toString();
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> payNow() async {
    if (isLoading || items.isEmpty) return;

    setState(() {
      isLoading = true;
    });

    try {
      // 1. Ambil token login
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null || token.isEmpty) {
        throw Exception('Token login tidak ditemukan. Silakan login kembali.');
      }

      final headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      };

      // 2. Siapkan produk dan jumlah sesuai isi keranjang
      final orderItems = items.map((item) {
        return {'productId': item.product.id, 'jumlah': item.quantity};
      }).toList();

      // 3. Buat pesanan
      final orderResponse = await http.post(
        Uri.parse('$baseUrl/orders'),
        headers: headers,
        body: jsonEncode({'items': orderItems}),
      );

      final orderData = decodeBody(orderResponse.body);

      if (orderResponse.statusCode != 201) {
        throw Exception(
          errorMessage(
            orderData,
            'Gagal membuat pesanan (${orderResponse.statusCode}).',
          ),
        );
      }

      final orderResult = orderData['data'];

      if (orderResult is! Map || orderResult['orderId'] == null) {
        throw Exception('ID pesanan tidak ditemukan.');
      }

      final orderId = orderResult['orderId'];

      // 4. Buat transaksi pembayaran Midtrans
      final paymentResponse = await http.post(
        Uri.parse('$baseUrl/payments/$orderId'),
        headers: headers,
      );

      final paymentData = decodeBody(paymentResponse.body);

      if (paymentResponse.statusCode != 201) {
        throw Exception(
          errorMessage(
            paymentData,
            'Gagal membuat pembayaran (${paymentResponse.statusCode}).',
          ),
        );
      }

      final payment = paymentData['payment'];

      if (payment is! Map) {
        throw Exception('Data pembayaran tidak ditemukan.');
      }

      final redirectUrl = payment['redirectUrl']?.toString();

      if (redirectUrl == null || redirectUrl.isEmpty) {
        throw Exception('URL pembayaran tidak ditemukan.');
      }

      // 5. Buka halaman pembayaran Midtrans
      final uri = Uri.tryParse(redirectUrl);

      if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) {
        throw Exception('URL pembayaran tidak valid.');
      }

      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!launched) {
        throw Exception('Tidak dapat membuka halaman pembayaran.');
      }

      // Keranjang dikosongkan setelah pesanan dan pembayaran dibuat.
      _cart.clear();

      showMessage('Pesanan #$orderId berhasil dibuat. Selesaikan pembayaran.');

      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (error) {
      showMessage(error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F0E5),
      appBar: AppBar(
        title: const Text(
          'Checkout',
          style: TextStyle(
            color: Color(0xFF75452F),
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: const Color(0xFFF7F0E5),
        elevation: 0,
      ),
      body: items.isEmpty
          ? const Center(
              child: Text(
                'Keranjang masih kosong.',
                style: TextStyle(color: Color(0xFF967B68)),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text(
                  'Ringkasan Pesanan',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF75452F),
                  ),
                ),
                const SizedBox(height: 16),

                ...items.map((item) {
                  final price = double.tryParse(item.product.harga) ?? 0;

                  return Card(
                    color: Colors.white,
                    child: ListTile(
                      leading: const Icon(
                        Icons.bakery_dining,
                        color: Color(0xFF75452F),
                      ),
                      title: Text(item.product.nama),
                      subtitle: Text('Jumlah: ${item.quantity}'),
                      trailing: Text(
                        formatRupiah(price * item.quantity),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  );
                }),

                const SizedBox(height: 24),

                const Text(
                  'Metode Pembayaran',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 10),

                const Card(
                  color: Colors.white,
                  child: ListTile(
                    leading: Icon(Icons.payment, color: Color(0xFF75452F)),
                    title: Text('Midtrans'),
                    subtitle: Text(
                      'Pilih GoPay atau Transfer Bank pada halaman pembayaran.',
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                const Text(
                  'Rincian Pembayaran',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 12),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total Item'),
                    Text('${_cart.totalItems} produk'),
                  ],
                ),

                const SizedBox(height: 8),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [const Text('Subtotal'), Text(formatRupiah(total))],
                ),

                const Divider(height: 24),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total Pembayaran',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                      ),
                    ),
                    Text(
                      formatRupiah(total),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 19,
                        color: Color(0xFF75452F),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 30),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: isLoading ? null : payNow,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF75452F),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.grey,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: isLoading
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Text(
                            'BAYAR SEKARANG',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                  ),
                ),
              ],
            ),
    );
  }
}
