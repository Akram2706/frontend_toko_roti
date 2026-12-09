
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const String orderBaseUrl = 'http://localhost:5000/api/orders';

class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({super.key});

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  List<dynamic> orders = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    fetchOrders();
  }

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  Future<Map<String, String>> _headers() async {
    final token = await _getToken();

    if (token == null || token.isEmpty) {
      throw Exception('Token login tidak ditemukan. Silakan login ulang.');
    }

    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  Future<void> fetchOrders() async {
    if (mounted) {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });
    }

    try {
      final response = await http.get(
        Uri.parse(orderBaseUrl),
        headers: await _headers(),
      );

      final result = jsonDecode(response.body);

      if (response.statusCode != 200) {
        throw Exception(result['message'] ?? 'Gagal mengambil pesanan.');
      }

      if (!mounted) return;

      setState(() {
        orders = result['data'] ?? [];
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

  String formatRupiah(dynamic value) {
    final number = double.tryParse(value.toString()) ?? 0;
    final formatted = number.toStringAsFixed(0);
    final result = formatted.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );
    return 'Rp $result';
  }

  String formatDate(dynamic value) {
    if (value == null) return '-';

    try {
      final date = DateTime.parse(value.toString()).toLocal();
      return '${date.day.toString().padLeft(2, '0')}/'
          '${date.month.toString().padLeft(2, '0')}/'
          '${date.year} '
          '${date.hour.toString().padLeft(2, '0')}:'
          '${date.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return value.toString();
    }
  }

  Color statusColor(String status) {
    switch (status) {
      case 'menunggu':
        return Colors.orange;
      case 'diproses':
        return Colors.blue;
      case 'selesai':
        return Colors.green;
      case 'dibatalkan':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Widget statusBadge(String status) {
    final color = statusColor(status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F0E5),
      appBar: AppBar(
        title: const Text(
          'Manajemen Pesanan',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFF75452F),
          ),
        ),
        backgroundColor: const Color(0xFFF7F0E5),
        elevation: 0,
        actions: [
          IconButton(
            onPressed: fetchOrders,
            icon: const Icon(Icons.refresh, color: Color(0xFF75452F)),
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 45, color: Colors.red),
              const SizedBox(height: 12),
              Text(errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: fetchOrders,
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (orders.isEmpty) {
      return const Center(
        child: Text(
          'Belum ada pesanan.',
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: fetchOrders,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: orders.length,
        itemBuilder: (context, index) {
          final order = orders[index];
          final status = order['status']?.toString() ?? 'menunggu';

          return Card(
            color: Colors.white,
            margin: const EdgeInsets.only(bottom: 12),
            elevation: 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AdminOrderDetailScreen(
                      orderId: order['id'],
                    ),
                  ),
                );

                fetchOrders();
              },
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Pesanan #${order['id']}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Color(0xFF75452F),
                          ),
                        ),
                        statusBadge(status),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text('ID Pelanggan: ${order['customerId'] ?? '-'}'),
                    const SizedBox(height: 5),
                    Text(
                      formatDate(order['createdAt']),
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                    const Divider(height: 22),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total Pesanan',
                          style: TextStyle(fontWeight: FontWeight.w500),
                        ),
                        Text(
                          formatRupiah(order['totalHarga']),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF75452F),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: const [
                        Text(
                          'Lihat Detail',
                          style: TextStyle(
                            color: Color(0xFFD99A52),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(width: 5),
                        Icon(
                          Icons.arrow_forward_ios,
                          size: 13,
                          color: Color(0xFFD99A52),
                        ),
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
}

class AdminOrderDetailScreen extends StatefulWidget {
  final dynamic orderId;

  const AdminOrderDetailScreen({
    super.key,
    required this.orderId,
  });

  @override
  State<AdminOrderDetailScreen> createState() =>
      _AdminOrderDetailScreenState();
}

class _AdminOrderDetailScreenState extends State<AdminOrderDetailScreen> {
  Map<String, dynamic>? order;
  bool isLoading = true;
  bool isUpdating = false;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    fetchDetail();
  }

  Future<Map<String, String>> _headers() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token == null || token.isEmpty) {
      throw Exception('Token login tidak ditemukan.');
    }

    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  Future<void> fetchDetail() async {
    try {
      final response = await http.get(
        Uri.parse('$orderBaseUrl/${widget.orderId}'),
        headers: await _headers(),
      );

      final result = jsonDecode(response.body);

      if (response.statusCode != 200) {
        throw Exception(result['message'] ?? 'Gagal mengambil detail.');
      }

      if (!mounted) return;

      setState(() {
        order = Map<String, dynamic>.from(result['data']);
        isLoading = false;
        errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString().replaceFirst('Exception: ', '');
        isLoading = false;
      });
    }
  }

  Future<void> updateStatus(String status) async {
    setState(() => isUpdating = true);

    try {
      final response = await http.patch(
        Uri.parse('$orderBaseUrl/${widget.orderId}/status'),
        headers: await _headers(),
        body: jsonEncode({'status': status}),
      );

      final result = jsonDecode(response.body);

      if (response.statusCode != 200) {
        throw Exception(
          result['message'] ?? 'Gagal memperbarui status pesanan.',
        );
      }

      await fetchDetail();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['message'] ?? 'Status berhasil diperbarui.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => isUpdating = false);
      }
    }
  }

  String formatRupiah(dynamic value) {
    final number = double.tryParse(value.toString()) ?? 0;
    final formatted = number.toStringAsFixed(0);
    final result = formatted.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );
    return 'Rp $result';
  }

  String formatDate(dynamic value) {
    if (value == null) return '-';

    try {
      final date = DateTime.parse(value.toString()).toLocal();
      return '${date.day.toString().padLeft(2, '0')}/'
          '${date.month.toString().padLeft(2, '0')}/'
          '${date.year} '
          '${date.hour.toString().padLeft(2, '0')}:'
          '${date.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return value.toString();
    }
  }

  Color statusColor(String status) {
    switch (status) {
      case 'menunggu':
        return Colors.orange;
      case 'diproses':
        return Colors.blue;
      case 'selesai':
        return Colors.green;
      case 'dibatalkan':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Widget infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: Colors.grey),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F0E5),
      appBar: AppBar(
        title: const Text(
          'Detail Pesanan',
          style: TextStyle(
            color: Color(0xFF75452F),
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: const Color(0xFFF7F0E5),
        elevation: 0,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (errorMessage != null || order == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                errorMessage ?? 'Data pesanan tidak ditemukan.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () {
                  setState(() => isLoading = true);
                  fetchDetail();
                },
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    final status = order!['status']?.toString() ?? 'menunggu';
    final payment = order!['payment'];
    final items = (order!['items'] as List?) ?? [];

    final paymentStatus =
        payment is Map ? payment['transactionStatus']?.toString() : null;

    final paymentSuccessful =
        paymentStatus == 'settlement' || paymentStatus == 'capture';

    final canProcess = status == 'menunggu' && paymentSuccessful;
    final canComplete = status == 'diproses';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pesanan #${order!['id']}',
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF75452F),
                  ),
                ),
                const SizedBox(height: 12),
                infoRow('Status', status.toUpperCase()),
                infoRow('ID Pelanggan', '${order!['customerId'] ?? '-'}'),
                infoRow('Tanggal', formatDate(order!['createdAt'])),
                infoRow('Total', formatRupiah(order!['totalHarga'])),
                infoRow('Catatan', '${order!['catatan'] ?? '-'}'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        Card(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Daftar Produk',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF75452F),
                  ),
                ),
                const SizedBox(height: 10),
                if (items.isEmpty)
                  const Text('Tidak ada detail produk.')
                else
                  ...items.map((item) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Produk #${item['productId']}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${item['jumlah']} x ${formatRupiah(item['hargaSatuan'])}',
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: Text(
                              formatRupiah(item['subtotal']),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF75452F),
                              ),
                            ),
                          ),
                          const Divider(),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        Card(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Informasi Pembayaran',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF75452F),
                  ),
                ),
                const SizedBox(height: 10),
                if (payment == null)
                  const Text('Belum ada transaksi pembayaran.')
                else ...[
                  infoRow(
                    'Status Transaksi',
                    '${payment['transactionStatus'] ?? '-'}',
                  ),
                  infoRow(
                    'Metode',
                    '${payment['paymentType'] ?? '-'}',
                  ),
                  infoRow(
                    'Jumlah',
                    formatRupiah(payment['grossAmount']),
                  ),
                  infoRow(
                    'Transaction ID',
                    '${payment['transactionId'] ?? '-'}',
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        if (canProcess)
          SizedBox(
            height: 48,
            child: ElevatedButton(
              onPressed: isUpdating ? null : () => updateStatus('diproses'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF75452F),
                foregroundColor: Colors.white,
              ),
              child: isUpdating
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('Proses Pesanan'),
            ),
          ),

        if (status == 'menunggu' && !paymentSuccessful)
          const Text(
            'Pesanan belum bisa diproses karena pembayaran belum berhasil.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.orange),
          ),

        if (canComplete)
          SizedBox(
            height: 48,
            child: ElevatedButton(
              onPressed: isUpdating ? null : () => updateStatus('selesai'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
              child: isUpdating
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('Selesaikan Pesanan'),
            ),
          ),

        if (status == 'selesai' || status == 'dibatalkan')
          Center(
            child: Text(
              'Pesanan sudah ${status.toUpperCase()}.',
              style: TextStyle(
                color: statusColor(status),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
      ],
    );
  }
}
  