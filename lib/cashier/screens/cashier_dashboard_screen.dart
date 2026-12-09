import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../auth/screens/login_screen.dart';
import 'cashier_order_detail_screen.dart';

class CashierDashboardScreen extends StatefulWidget {
  const CashierDashboardScreen({super.key});

  @override
  State<CashierDashboardScreen> createState() => _CashierDashboardScreenState();
}

class _CashierDashboardScreenState extends State<CashierDashboardScreen> {
  static const String baseUrl = 'http://localhost:5000/api';

  static const Color brown = Color(0xFF75452F);
  static const Color cream = Color(0xFFF7F0E5);
  static const Color caramel = Color(0xFFD99A52);

  List<Map<String, dynamic>> orders = [];

  bool isLoading = true;
  String? errorMessage;
  String filter = 'Semua';

  @override
  void initState() {
    super.initState();
    loadOrders();
  }

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  Future<void> loadOrders() async {
    if (mounted) {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });
    }

    try {
      final token = await getToken();

      if (token == null || token.isEmpty) {
        throw Exception('Token login tidak ditemukan. Silakan login ulang.');
      }

      final response = await http.get(
        Uri.parse('$baseUrl/orders'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode != 200) {
        throw Exception('Gagal mengambil pesanan (${response.statusCode})');
      }

      final decoded = jsonDecode(response.body);
      dynamic rawOrders;

      if (decoded is List) {
        rawOrders = decoded;
      } else if (decoded is Map) {
        rawOrders = decoded['data'] ?? decoded['orders'] ?? decoded['pesanan'];

        if (rawOrders is Map) {
          rawOrders = rawOrders['orders'] ?? rawOrders['pesanan'];
        }
      }

      if (rawOrders is! List) {
        throw Exception('Format data pesanan dari server tidak sesuai.');
      }

      final parsedOrders = rawOrders
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      if (!mounted) return;

      setState(() {
        orders = parsedOrders;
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

  Map<String, dynamic>? paymentData(Map<String, dynamic> order) {
    final payment = order['payment'] ?? order['pembayaran'];

    if (payment is Map) {
      return Map<String, dynamic>.from(payment);
    }

    return null;
  }

  String paymentStatus(Map<String, dynamic> order) {
    final payment = paymentData(order);

    return (payment?['transactionStatus'] ??
            payment?['transaction_status'] ??
            payment?['status'] ??
            'unpaid')
        .toString()
        .toLowerCase();
  }

  bool isPaymentSuccessful(Map<String, dynamic> order) {
    return ['settlement', 'capture'].contains(paymentStatus(order));
  }

  String paymentLabel(Map<String, dynamic> order) {
    switch (paymentStatus(order)) {
      case 'settlement':
        return 'Sudah Dibayar';
      case 'capture':
        return 'Pembayaran Berhasil';
      case 'pending':
        return 'Menunggu Pembayaran';
      case 'expire':
        return 'Pembayaran Kedaluwarsa';
      case 'cancel':
        return 'Pembayaran Dibatalkan';
      case 'deny':
        return 'Pembayaran Ditolak';
      case 'refund':
      case 'partial_refund':
        return 'Refund';
      case 'unpaid':
        return 'Belum Ada Pembayaran';
      default:
        return paymentStatus(order);
    }
  }

  Color paymentColor(Map<String, dynamic> order) {
    if (isPaymentSuccessful(order)) return Colors.green;

    switch (paymentStatus(order)) {
      case 'refund':
      case 'partial_refund':
        return Colors.purple;
      case 'expire':
      case 'cancel':
      case 'deny':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  Future<void> updateOrderStatus(
    Map<String, dynamic> order,
    String nextStatus,
  ) async {
    final id = order['id'] ?? order['id_pesanan'];

    if (id == null) {
      showMessage('ID pesanan tidak ditemukan');
      return;
    }

    if (nextStatus == 'diproses' && !isPaymentSuccessful(order)) {
      showMessage('Pembayaran belum berhasil. Pesanan tidak dapat diproses.');
      return;
    }

    try {
      final token = await getToken();

      if (token == null || token.isEmpty) {
        showMessage('Token login tidak ditemukan');
        return;
      }

      final response = await http.patch(
        Uri.parse('$baseUrl/orders/$id/status'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'status': nextStatus}),
      );

      final decoded = response.body.isNotEmpty
          ? jsonDecode(response.body)
          : null;

      if (!mounted) return;

      if (response.statusCode == 200) {
        showMessage('Status pesanan berhasil diperbarui');
        await loadOrders();
      } else {
        showMessage(
          decoded is Map
              ? decoded['message']?.toString() ??
                    'Gagal memperbarui status pesanan'
              : 'Gagal memperbarui status pesanan',
        );
      }
    } catch (e) {
      if (!mounted) return;
      showMessage('Terjadi kesalahan saat memperbarui pesanan');
    }
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove('token');
    await prefs.remove('role');
    await prefs.remove('nama');

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  String orderStatus(Map<String, dynamic> order) {
    return (order['status'] ?? order['status_pesanan'] ?? 'menunggu')
        .toString()
        .toLowerCase();
  }

  String orderId(Map<String, dynamic> order) {
    return (order['id'] ?? order['id_pesanan'] ?? '-').toString();
  }

  String customerName(Map<String, dynamic> order) {
    final customer = order['user'] ?? order['pelanggan'] ?? order['customer'];

    if (customer is Map) {
      return (customer['nama'] ?? customer['name'] ?? 'Pelanggan').toString();
    }

    return (order['nama_pelanggan'] ?? 'Pelanggan').toString();
  }

  String orderTotal(Map<String, dynamic> order) {
    final value =
        order['total_harga'] ?? order['totalHarga'] ?? order['total'] ?? 0;

    final amount = double.tryParse(value.toString()) ?? 0;
    return 'Rp ${amount.toStringAsFixed(0)}';
  }

  List<Map<String, dynamic>> get filteredOrders {
    if (filter == 'Semua') return orders;

    final statusMap = {
      'Menunggu': 'menunggu',
      'Diproses': 'diproses',
      'Selesai': 'selesai',
    };

    return orders
        .where((order) => orderStatus(order) == statusMap[filter])
        .toList();
  }

  Color statusColor(String status) {
    switch (status) {
      case 'diproses':
        return Colors.blue;
      case 'selesai':
        return Colors.green;
      case 'dibatalkan':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  String statusLabel(String status) {
    switch (status) {
      case 'diproses':
        return 'Diproses';
      case 'selesai':
        return 'Selesai';
      case 'dibatalkan':
        return 'Dibatalkan';
      default:
        return 'Menunggu';
    }
  }

  void openOrderDetail(Map<String, dynamic> order) {
    final id = order['id'] ?? order['id_pesanan'];

    if (id == null) {
      showMessage('ID pesanan tidak ditemukan');
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            CashierOrderDetailScreen(orderId: id, initialOrder: order),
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
        title: const Text(
          'Cashier Dashboard',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: loadOrders,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
          IconButton(
            onPressed: logout,
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            buildWelcomeCard(),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 18),
              child: Text(
                'Order Management',
                style: TextStyle(
                  color: brown,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 12),
            buildFilter(),
            const SizedBox(height: 10),
            Expanded(child: buildOrderList()),
          ],
        ),
      ),
    );
  }

  Widget buildWelcomeCard() {
    return FutureBuilder<SharedPreferences>(
      future: SharedPreferences.getInstance(),
      builder: (context, snapshot) {
        final nama = snapshot.data?.getString('nama') ?? 'Kasir';

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.all(18),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: brown,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.point_of_sale, color: Colors.white, size: 38),
              const SizedBox(height: 12),
              Text(
                'Welcome, $nama!',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Manage customer orders here.',
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 14),
              Text(
                '${orders.length} total orders',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget buildFilter() {
    final filters = ['Semua', 'Menunggu', 'Diproses', 'Selesai'];

    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        children: filters.map((item) {
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(item),
              selected: filter == item,
              selectedColor: caramel,
              onSelected: (_) {
                setState(() => filter = item);
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget buildOrderList() {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator(color: brown));
    }

    if (errorMessage != null) {
      return Center(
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
                onPressed: loadOrders,
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    final displayedOrders = filteredOrders;

    if (displayedOrders.isEmpty) {
      return const Center(
        child: Text('Belum ada pesanan.', style: TextStyle(color: brown)),
      );
    }

    return RefreshIndicator(
      onRefresh: loadOrders,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 20),
        itemCount: displayedOrders.length,
        itemBuilder: (context, index) {
          final order = displayedOrders[index];
          final status = orderStatus(order);
          final paid = isPaymentSuccessful(order);
          final payColor = paymentColor(order);

          return Card(
            color: Colors.white,
            elevation: 0,
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => openOrderDetail(order),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Order #${orderId(order)}',
                            style: const TextStyle(
                              color: brown,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        buildStatusBadge(
                          statusLabel(status),
                          statusColor(status),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      customerName(order),
                      style: const TextStyle(
                        color: brown,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      orderTotal(order),
                      style: const TextStyle(
                        color: caramel,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Icon(
                          paid ? Icons.check_circle : Icons.payment,
                          size: 17,
                          color: payColor,
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            'Pembayaran: ${paymentLabel(order)}',
                            style: TextStyle(
                              color: payColor,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    if (status == 'menunggu' && paid)
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () => updateOrderStatus(order, 'diproses'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: brown,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Proses Pesanan'),
                        ),
                      ),

                    if (status == 'menunggu' && !paid)
                      const Text(
                        'Pesanan belum dapat diproses sampai pembayaran berhasil.',
                        style: TextStyle(color: Colors.orange, fontSize: 12),
                      ),

                    if (status == 'diproses')
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () => updateOrderStatus(order, 'selesai'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: brown,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Tandai Selesai'),
                        ),
                      ),

                    const SizedBox(height: 8),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          'Lihat Detail',
                          style: TextStyle(
                            color: brown,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(width: 5),
                        Icon(Icons.arrow_forward_ios, color: brown, size: 13),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget buildStatusBadge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }
}
