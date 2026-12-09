
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const String userBaseUrl = 'http://localhost:5000/api/users';

class AdminCustomersScreen extends StatefulWidget {
  const AdminCustomersScreen({super.key});

  @override
  State<AdminCustomersScreen> createState() => _AdminCustomersScreenState();
}

class _AdminCustomersScreenState extends State<AdminCustomersScreen> {
  List<dynamic> customers = [];
  List<dynamic> filteredCustomers = [];

  bool isLoading = true;
  String? errorMessage;

  final TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    fetchCustomers();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<Map<String, String>> getHeaders() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token == null || token.isEmpty) {
      throw Exception('Token login tidak ditemukan. Silakan login ulang.');
    }

    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  Future<void> fetchCustomers() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final response = await http.get(
        Uri.parse(userBaseUrl),
        headers: await getHeaders(),
      );

      final result = jsonDecode(response.body);

      if (response.statusCode != 200) {
        throw Exception(
          result['message'] ?? 'Gagal mengambil data pelanggan.',
        );
      }

      final List<dynamic> allUsers = result['data'] ?? [];

      // Hanya mengambil akun pelanggan.
      final customerData = allUsers.where((user) {
        return user['role'] == 'pelanggan';
      }).toList();

      if (!mounted) return;

      setState(() {
        customers = customerData;
        filteredCustomers = customerData;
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

  void searchCustomers(String query) {
    final keyword = query.toLowerCase();

    setState(() {
      filteredCustomers = customers.where((customer) {
        final nama = (customer['nama'] ?? '').toString().toLowerCase();
        final email = (customer['email'] ?? '').toString().toLowerCase();

        return nama.contains(keyword) || email.contains(keyword);
      }).toList();
    });
  }

  String formatDate(dynamic value) {
    if (value == null) return '-';

    try {
      final date = DateTime.parse(value.toString()).toLocal();

      return '${date.day.toString().padLeft(2, '0')}/'
          '${date.month.toString().padLeft(2, '0')}/'
          '${date.year}';
    } catch (_) {
      return value.toString();
    }
  }

  void openCustomerDetail(dynamic customer) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AdminCustomerDetailScreen(
          customerId: customer['id'],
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
          'Data Pelanggan',
          style: TextStyle(
            color: Color(0xFF75452F),
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: const Color(0xFFF7F0E5),
        elevation: 0,
        actions: [
          IconButton(
            onPressed: fetchCustomers,
            icon: const Icon(
              Icons.refresh,
              color: Color(0xFF75452F),
            ),
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 45,
                color: Colors.red,
              ),
              const SizedBox(height: 12),
              Text(
                errorMessage!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: fetchCustomers,
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: fetchCustomers,
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          // Total pelanggan
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF75452F),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 25,
                  backgroundColor: Colors.white24,
                  child: Icon(
                    Icons.people_alt_outlined,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 15),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total Pelanggan',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${customers.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 25,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          const Text(
            'Daftar Pelanggan',
            style: TextStyle(
              color: Color(0xFF75452F),
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 12),

          // Pencarian
          TextField(
            controller: searchController,
            onChanged: searchCustomers,
            decoration: InputDecoration(
              hintText: 'Cari nama atau email pelanggan...',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              suffixIcon: searchController.text.isNotEmpty
                  ? IconButton(
                      onPressed: () {
                        searchController.clear();
                        searchCustomers('');
                      },
                      icon: const Icon(Icons.close),
                    )
                  : null,
            ),
          ),

          const SizedBox(height: 16),

          if (filteredCustomers.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 35),
              child: Column(
                children: [
                  const Icon(
                    Icons.person_search,
                    size: 55,
                    color: Colors.grey,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    customers.isEmpty
                        ? 'Belum ada pelanggan terdaftar.'
                        : 'Pelanggan tidak ditemukan.',
                    style: const TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            )
          else
            ...filteredCustomers.map((customer) {
              final nama = customer['nama']?.toString() ?? '-';
              final email = customer['email']?.toString() ?? '-';

              return Card(
                color: Colors.white,
                margin: const EdgeInsets.only(bottom: 12),
                elevation: 1,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFFD99A52).withOpacity(0.2),
                    child: Text(
                      nama.isNotEmpty ? nama[0].toUpperCase() : '?',
                      style: const TextStyle(
                        color: Color(0xFF75452F),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  title: Text(
                    nama,
                    style: const TextStyle(
                      color: Color(0xFF75452F),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Text(email),
                  ),
                  trailing: const Icon(
                    Icons.arrow_forward_ios,
                    size: 16,
                    color: Color(0xFFD99A52),
                  ),
                  onTap: () => openCustomerDetail(customer),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class AdminCustomerDetailScreen extends StatefulWidget {
  final dynamic customerId;

  const AdminCustomerDetailScreen({
    super.key,
    required this.customerId,
  });

  @override
  State<AdminCustomerDetailScreen> createState() =>
      _AdminCustomerDetailScreenState();
}

class _AdminCustomerDetailScreenState
    extends State<AdminCustomerDetailScreen> {
  Map<String, dynamic>? customer;
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    fetchDetail();
  }

  Future<Map<String, String>> getHeaders() async {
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
        Uri.parse('$userBaseUrl/${widget.customerId}'),
        headers: await getHeaders(),
      );

      final result = jsonDecode(response.body);

      if (response.statusCode != 200) {
        throw Exception(
          result['message'] ?? 'Gagal mengambil detail pelanggan.',
        );
      }

      if (!mounted) return;

      setState(() {
        customer = Map<String, dynamic>.from(result['data']);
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

  Widget detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                color: Color(0xFF75452F),
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String formatDate(dynamic value) {
    if (value == null) return '-';

    try {
      final date = DateTime.parse(value.toString()).toLocal();

      return '${date.day.toString().padLeft(2, '0')}/'
          '${date.month.toString().padLeft(2, '0')}/'
          '${date.year}';
    } catch (_) {
      return value.toString();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F0E5),
      appBar: AppBar(
        title: const Text(
          'Detail Pelanggan',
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
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (errorMessage != null || customer == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                errorMessage ?? 'Data pelanggan tidak ditemukan.',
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

    final nama = customer!['nama']?.toString() ?? '-';

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Container(
          padding: const EdgeInsets.all(25),
          decoration: BoxDecoration(
            color: const Color(0xFF75452F),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              CircleAvatar(
                radius: 38,
                backgroundColor: Colors.white24,
                child: Text(
                  nama.isNotEmpty ? nama[0].toUpperCase() : '?',
                  style: const TextStyle(
                    fontSize: 30,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                nama,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Pelanggan Jeje Bakery',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        Card(
          color: Colors.white,
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Informasi Pelanggan',
                  style: TextStyle(
                    color: Color(0xFF75452F),
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(height: 12),
                detailRow('ID Pelanggan', '${customer!['id'] ?? '-'}'),
                const Divider(),
                detailRow('Nama', nama),
                const Divider(),
                detailRow(
                  'Email',
                  '${customer!['email'] ?? '-'}',
                ),
                const Divider(),
                detailRow(
                  'Role',
                  '${customer!['role'] ?? '-'}',
                ),
                const Divider(),
                detailRow(
                  'Tanggal Bergabung',
                  formatDate(customer!['createdAt']),
                ),
                const Divider(),
                detailRow(
                  'Terakhir Diperbarui',
                  formatDate(customer!['updatedAt']),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
