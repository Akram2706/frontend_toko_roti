import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AdminReportsScreen extends StatefulWidget {
  const AdminReportsScreen({super.key});

  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen> {
  static const String apiUrl = 'http://localhost:5000/api/reports';

  static const Color brown = Color(0xFF75452F);
  static const Color cream = Color(0xFFF7F0E5);
  static const Color caramel = Color(0xFFD99A52);

  DateTime _startDate = DateTime.now().subtract(const Duration(days: 6));
  DateTime _endDate = DateTime.now();

  bool _isLoading = true;
  String? _errorMessage;

  Map<String, dynamic> _summary = {};
  List<dynamic> _topProducts = [];
  List<dynamic> _salesHistory = [];

  @override
  void initState() {
    super.initState();
    _fetchReport();
  }

  String _dateString(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  Future<void> _fetchReport() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) {
        throw Exception('Token login tidak ditemukan.');
      }

      final uri = Uri.parse(apiUrl).replace(
        queryParameters: {
          'startDate': _dateString(_startDate),
          'endDate': _dateString(_endDate),
        },
      );

      final response = await http.get(
        uri,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      final result = jsonDecode(response.body);

      if (response.statusCode != 200) {
        throw Exception(
          result['message'] ?? 'Gagal mengambil laporan penjualan.',
        );
      }

      if (!mounted) return;

      setState(() {
        _summary = Map<String, dynamic>.from(result['summary'] ?? {});
        _topProducts = List<dynamic>.from(result['produkTerlaris'] ?? []);
        _salesHistory = List<dynamic>.from(result['riwayatPenjualan'] ?? []);
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _selectDate({required bool isStart}) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: isStart ? _startDate : _endDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: brown,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: brown,
            ),
          ),
          child: child!,
        );
      },
    );

    if (selected == null) return;

    setState(() {
      if (isStart) {
        _startDate = selected;
        if (_startDate.isAfter(_endDate)) {
          _endDate = selected;
        }
      } else {
        _endDate = selected;
        if (_endDate.isBefore(_startDate)) {
          _startDate = selected;
        }
      }
    });

    _fetchReport();
  }

  String _rupiah(dynamic value) {
    final number = (num.tryParse(value.toString()) ?? 0).toInt();
    final formatted = number.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );
    return 'Rp$formatted';
  }

  String _formatDate(dynamic value) {
    if (value == null) return '-';

    final date = DateTime.tryParse(value.toString())?.toLocal();
    if (date == null) return value.toString();

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  Widget _summaryCard(
    String title,
    dynamic value,
    IconData icon,
    Color color, {
    bool isCurrency = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: [
          Container(
            width: 45,
            height: 45,
            decoration: BoxDecoration(
              color: color.withAlpha(25),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                ),
                const SizedBox(height: 5),
                Text(
                  isCurrency ? _rupiah(value) : (value ?? 0).toString(),
                  style: const TextStyle(
                    color: brown,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, top: 22),
      child: Text(
        title,
        style: const TextStyle(
          color: brown,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _dateButton(String label, DateTime date, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
              ),
              const SizedBox(height: 5),
              Row(
                children: [
                  const Icon(Icons.calendar_month, color: brown, size: 17),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _dateString(date),
                      style: const TextStyle(
                        color: brown,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopProducts() {
    if (_topProducts.isEmpty) {
      return const Text('Belum ada data produk terjual.');
    }

    return Column(
      children: _topProducts.map((product) {
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Row(
            children: [
              const CircleAvatar(
                backgroundColor: Color(0xFFEFE1D3),
                child: Icon(Icons.bakery_dining, color: brown),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product['namaProduk']?.toString() ?? '-',
                      style: const TextStyle(
                        color: brown,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${product['totalTerjual'] ?? 0} terjual',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                _rupiah(product['totalPendapatan']),
                style: const TextStyle(
                  color: brown,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSalesHistory() {
    if (_salesHistory.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(15),
        child: Text('Belum ada transaksi pada periode ini.'),
      );
    }

    return Column(
      children: _salesHistory.map((order) {
        final refund =
            (num.tryParse((order['jumlahRefund'] ?? 0).toString()) ?? 0) > 0;

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Pesanan #${order['orderId'] ?? '-'}',
                    style: const TextStyle(
                      color: brown,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    _formatDate(order['tanggal']),
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
                  ),
                ],
              ),
              const Divider(height: 20),
              Text('Pelanggan: ${order['namaPelanggan'] ?? '-'}'),
              const SizedBox(height: 6),
              Text('Status pesanan: ${order['statusPesanan'] ?? '-'}'),
              const SizedBox(height: 6),
              Text('Status pembayaran: ${order['statusPembayaran'] ?? '-'}'),
              if (refund) ...[
                const SizedBox(height: 6),
                Text('Refund: ${_rupiah(order['jumlahRefund'])}'),
              ],
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Pendapatan bersih',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    _rupiah(order['pendapatanBersih']),
                    style: const TextStyle(
                      color: brown,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        title: const Text(
          'Laporan Penjualan',
          style: TextStyle(color: brown, fontWeight: FontWeight.bold),
        ),
        backgroundColor: cream,
        elevation: 0,
        iconTheme: const IconThemeData(color: brown),
        actions: [
          IconButton(onPressed: _fetchReport, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: brown))
          : _errorMessage != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, color: brown, size: 42),
                    const SizedBox(height: 12),
                    Text(_errorMessage!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _fetchReport,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: brown,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _fetchReport,
              child: ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  const Text(
                    'Periode Laporan',
                    style: TextStyle(
                      color: brown,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _dateButton(
                        'Dari tanggal',
                        _startDate,
                        () => _selectDate(isStart: true),
                      ),
                      const SizedBox(width: 10),
                      _dateButton(
                        'Sampai tanggal',
                        _endDate,
                        () => _selectDate(isStart: false),
                      ),
                    ],
                  ),

                  _sectionTitle('Ringkasan Penjualan'),
                  _summaryCard(
                    'Total Pendapatan',
                    _summary['totalPendapatan'],
                    Icons.payments_outlined,
                    Colors.green,
                    isCurrency: true,
                  ),
                  const SizedBox(height: 10),
                  _summaryCard(
                    'Jumlah Transaksi',
                    _summary['jumlahTransaksi'],
                    Icons.receipt_long_outlined,
                    Colors.blue,
                  ),
                  const SizedBox(height: 10),
                  _summaryCard(
                    'Pesanan Selesai',
                    _summary['jumlahPesananSelesai'],
                    Icons.check_circle_outline,
                    Colors.teal,
                  ),
                  const SizedBox(height: 10),
                  _summaryCard(
                    'Jumlah Refund',
                    _summary['jumlahRefund'],
                    Icons.assignment_return_outlined,
                    caramel,
                  ),

                  _sectionTitle('Produk Terlaris'),
                  _buildTopProducts(),

                  _sectionTitle('Riwayat Penjualan'),
                  _buildSalesHistory(),
                  const SizedBox(height: 20),
                ],
              ),
            ),
    );
  }
}
