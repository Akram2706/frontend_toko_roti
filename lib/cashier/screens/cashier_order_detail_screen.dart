import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class CashierOrderDetailScreen extends StatefulWidget {
  final dynamic orderId;
  final Map<String, dynamic>? initialOrder;

  const CashierOrderDetailScreen({
    super.key,
    required this.orderId,
    this.initialOrder,
  });

  @override
  State<CashierOrderDetailScreen> createState() =>
      _CashierOrderDetailScreenState();
}

class _CashierOrderDetailScreenState extends State<CashierOrderDetailScreen> {
  static const String baseUrl = 'http://localhost:5000/api';

  static const Color brown = Color(0xFF75452F);
  static const Color cream = Color(0xFFF7F0E5);

  Map<String, dynamic>? order;
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadOrderDetail();
  }

  Future<void> loadOrderDetail() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null || token.isEmpty) {
        throw Exception('Token login tidak ditemukan');
      }

      final response = await http.get(
        Uri.parse('$baseUrl/orders/${widget.orderId}'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      final decoded = jsonDecode(response.body);

      if (response.statusCode != 200) {
        throw Exception(
          decoded is Map
              ? decoded['message']?.toString() ??
                    'Gagal mengambil detail pesanan'
              : 'Gagal mengambil detail pesanan',
        );
      }

      dynamic rawOrder = decoded;

      if (rawOrder is Map && rawOrder['data'] != null) {
        rawOrder = rawOrder['data'];
      }

      if (rawOrder is Map && rawOrder['order'] != null) {
        rawOrder = rawOrder['order'];
      }

      if (rawOrder is! Map) {
        throw Exception('Format detail pesanan tidak sesuai');
      }

      if (!mounted) return;

      setState(() {
        order = Map<String, dynamic>.from(rawOrder);
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString().replaceFirst('Exception: ', '');
        isLoading = false;
      });
    }
  }

  String getValue(List<String> keys, {String fallback = '-'}) {
    if (order == null) return fallback;

    for (final key in keys) {
      final value = order![key];

      if (value != null && value.toString().isNotEmpty) {
        return value.toString();
      }
    }

    return fallback;
  }

  String formatRupiah(dynamic value) {
    final amount = double.tryParse(value.toString()) ?? 0;
    return 'Rp ${amount.toStringAsFixed(0)}';
  }

  List<Map<String, dynamic>> get orderItems {
    if (order == null) return [];

    dynamic items =
        order!['items'] ??
        order!['details'] ??
        order!['detail_pesanan'] ??
        order!['orderItems'];

    if (items is! List) return [];

    return items
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  String getItemName(Map<String, dynamic> item) {
    final product = item['product'] ?? item['produk'];

    if (product is Map) {
      return (product['nama'] ??
              product['nama_produk'] ??
              product['name'] ??
              product['judul'] ??
              'Produk')
          .toString();
    }

    return (item['nama_produk'] ??
            item['nama'] ??
            item['product_name'] ??
            'Produk')
        .toString();
  }

  dynamic getItemQuantity(Map<String, dynamic> item) {
    return item['jumlah'] ?? item['quantity'] ?? item['qty'] ?? 0;
  }

  dynamic getItemPrice(Map<String, dynamic> item) {
    return item['harga'] ??
        item['harga_produk'] ??
        item['price'] ??
        item['harga_satuan'] ??
        0;
  }

  dynamic getItemSubtotal(Map<String, dynamic> item) {
    return item['subtotal'] ??
        item['sub_total'] ??
        item['total_harga'] ??
        (double.tryParse(getItemPrice(item).toString()) ?? 0) *
            (double.tryParse(getItemQuantity(item).toString()) ?? 0);
  }

  String get paymentStatus {
    final payment =
        order?['payment'] ?? order?['pembayaran'] ?? order?['payments'];

    if (payment is Map) {
      return (payment['status'] ??
              payment['status_pembayaran'] ??
              'Belum diketahui')
          .toString();
    }

    if (payment is List && payment.isNotEmpty && payment.first is Map) {
      return (payment.first['status'] ?? 'Belum diketahui').toString();
    }

    return (order?['payment_status'] ??
            order?['status_pembayaran'] ??
            'Belum diketahui')
        .toString();
  }

  String get orderStatus {
    return getValue([
      'status',
      'status_pesanan',
    ], fallback: 'menunggu').toLowerCase();
  }

  Color statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'settlement':
      case 'capture':
      case 'selesai':
        return Colors.green;
      case 'diproses':
        return Colors.blue;
      case 'expire':
      case 'cancel':
      case 'deny':
      case 'dibatalkan':
      case 'refund':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  Widget infoRow(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(title, style: const TextStyle(color: Colors.black54)),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(color: brown, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget sectionCard({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: brown,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        backgroundColor: brown,
        foregroundColor: Colors.white,
        title: const Text('Order Details'),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: brown))
          : errorMessage != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, size: 45, color: brown),
                    const SizedBox(height: 12),
                    Text(errorMessage!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: loadOrderDetail,
                      child: const Text('Try Again'),
                    ),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: loadOrderDetail,
              child: ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  sectionCard(
                    title: 'Order Information',
                    child: Column(
                      children: [
                        infoRow(
                          'Order ID',
                          '#${getValue(['id', 'id_pesanan'], fallback: widget.orderId.toString())}',
                        ),
                        infoRow(
                          'Customer',
                          getValue(['nama_pelanggan'], fallback: 'Pelanggan'),
                        ),
                        infoRow('Order Status', orderStatus.toUpperCase()),
                        infoRow('Payment Status', paymentStatus.toUpperCase()),
                      ],
                    ),
                  ),

                  sectionCard(
                    title: 'Ordered Products',
                    child: orderItems.isEmpty
                        ? const Text(
                            'Detail produk tidak tersedia pada respons server.',
                            style: TextStyle(color: Colors.black54),
                          )
                        : Column(
                            children: orderItems.map((item) {
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                decoration: const BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(
                                      color: Color(0xFFEEEEEE),
                                    ),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      getItemName(item),
                                      style: const TextStyle(
                                        color: brown,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                      ),
                                    ),
                                    const SizedBox(height: 7),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          '${getItemQuantity(item)} x ${formatRupiah(getItemPrice(item))}',
                                          style: const TextStyle(
                                            color: Colors.black54,
                                          ),
                                        ),
                                        Text(
                                          formatRupiah(getItemSubtotal(item)),
                                          style: const TextStyle(
                                            color: brown,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                  ),

                  sectionCard(
                    title: 'Payment Summary',
                    child: Column(
                      children: [
                        infoRow(
                          'Total Payment',
                          formatRupiah(
                            getValue([
                              'total_harga',
                              'totalHarga',
                              'total',
                            ], fallback: '0'),
                          ),
                        ),
                        infoRow('Payment Status', paymentStatus.toUpperCase()),
                      ],
                    ),
                  ),

                  if (getValue(['catatan'], fallback: '').isNotEmpty)
                    sectionCard(
                      title: 'Customer Notes',
                      child: Text(
                        getValue(['catatan']),
                        style: const TextStyle(color: brown),
                      ),
                    ),

                  const SizedBox(height: 8),

                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back),
                      label: const Text('Back to Orders'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: brown,
                        side: const BorderSide(color: brown),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
