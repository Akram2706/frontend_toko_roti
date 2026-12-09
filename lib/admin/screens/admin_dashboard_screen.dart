import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../auth/screens/login_screen.dart';
import 'admin_products_screen.dart';
import 'admin_categories_screen.dart';
import 'admin_orders_screen.dart';
import 'admin_cashiers_screen.dart';
import 'admin_reports_screen.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  static const Color brown = Color(0xFF75452F);
  static const Color cream = Color(0xFFF7F0E5);
  static const Color caramel = Color(0xFFD99A52);

  Future<void> _logout(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove('token');
    await prefs.remove('role');
    await prefs.remove('nama');

    if (!context.mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (route) => false,
    );
  }

  void _openPage(BuildContext context, Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => page));
  }

  Widget _menuCard({
    required BuildContext context,
    required String title,
    required String description,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(12),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color.withAlpha(30),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 27),
            ),
            const SizedBox(height: 15),
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: brown,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              description,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        backgroundColor: cream,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text(
          'Jeje Bakery',
          style: TextStyle(color: brown, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Logout',
            onPressed: () => _logout(context),
            icon: const Icon(Icons.logout, color: brown),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: brown,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.storefront, color: Colors.white, size: 35),
                    const SizedBox(height: 15),
                    const Text(
                      'Admin Dashboard',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      'Welcome to Jeje Bakery Management System.',
                      style: TextStyle(
                        color: Colors.white.withAlpha(210),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              const Text(
                'Management Menu',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: brown,
                ),
              ),

              const SizedBox(height: 15),

              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: 1.15,
                children: [
                  _menuCard(
                    context: context,
                    title: 'Products',
                    description: 'Manage bakery products',
                    icon: Icons.inventory_2_outlined,
                    color: brown,
                    onTap: () {
                      _openPage(context, const AdminProductsScreen());
                    },
                  ),

                  _menuCard(
                    context: context,
                    title: 'Categories',
                    description: 'Manage product categories',
                    icon: Icons.category_outlined,
                    color: caramel,
                    onTap: () {
                      _openPage(context, const AdminCategoriesScreen());
                    },
                  ),

                  _menuCard(
                    context: context,
                    title: 'Orders',
                    description: 'Manage customer orders',
                    icon: Icons.receipt_long_outlined,
                    color: Colors.blue,
                    onTap: () {
                      _openPage(context, const AdminOrdersScreen());
                    },
                  ),

                  _menuCard(
                    context: context,
                    title: 'Customers',
                    description: 'View customer information',
                    icon: Icons.people_outline,
                    color: Colors.green,
                    onTap: () {
                      _openPage(context, const AdminCustomersScreen());
                    },
                  ),

                  _menuCard(
                    context: context,
                    title: 'Cashiers',
                    description: 'Manage cashier accounts',
                    icon: Icons.badge_outlined,
                    color: Colors.deepPurple,
                    onTap: () {
                      _openPage(context, const AdminCashiersScreen());
                    },
                  ),

                  _menuCard(
                    context: context,
                    title: 'Reports',
                    description: 'View sales reports',
                    icon: Icons.bar_chart_outlined,
                    color: Colors.teal,
                    onTap: () {
                      _openPage(context, const AdminReportsScreen());
                    },
                  ),
                ],
              ),

              const SizedBox(height: 25),
            ],
          ),
        ),
      ),
    );
  }
}

// ======================================================
// CUSTOMER MANAGEMENT
// ======================================================

class AdminCustomersScreen extends StatefulWidget {
  const AdminCustomersScreen({super.key});

  @override
  State<AdminCustomersScreen> createState() => _AdminCustomersScreenState();
}

class _AdminCustomersScreenState extends State<AdminCustomersScreen> {
  static const String apiUrl = 'http://localhost:5000/api/users';

  final TextEditingController _searchController = TextEditingController();

  List<Map<String, dynamic>> _customers = [];

  bool _isLoading = true;
  String? _errorMessage;

  static const Color brown = Color(0xFF75452F);
  static const Color cream = Color(0xFFF7F0E5);

  @override
  void initState() {
    super.initState();
    _fetchCustomers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchCustomers() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) {
        throw Exception('Login token not found.');
      }

      final response = await http.get(
        Uri.parse(apiUrl),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      final result = jsonDecode(response.body);

      if (response.statusCode == 200) {
        final List<dynamic> data = result['data'] ?? [];

        final customers = data
            .where((user) => user['role'] == 'pelanggan')
            .map<Map<String, dynamic>>(
              (user) => Map<String, dynamic>.from(user),
            )
            .toList();

        if (!mounted) return;

        setState(() {
          _customers = customers;
          _isLoading = false;
        });
      } else {
        throw Exception(result['message'] ?? 'Failed to load customers.');
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  List<Map<String, dynamic>> get _filteredCustomers {
    final keyword = _searchController.text.toLowerCase().trim();

    if (keyword.isEmpty) return _customers;

    return _customers.where((customer) {
      final nama = (customer['nama'] ?? '').toString().toLowerCase();
      final email = (customer['email'] ?? '').toString().toLowerCase();

      return nama.contains(keyword) || email.contains(keyword);
    }).toList();
  }

  void _showDetail(Map<String, dynamic> customer) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Customer Details',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  color: brown,
                ),
              ),
              const SizedBox(height: 20),
              _detailRow('ID', customer['id']),
              _detailRow('Name', customer['nama']),
              _detailRow('Email', customer['email']),
              _detailRow('Role', customer['role']),
              _detailRow('Created At', customer['createdAt']),
              const SizedBox(height: 15),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: brown,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Close'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _detailRow(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 125,
            child: Text(label, style: const TextStyle(color: Colors.grey)),
          ),
          Expanded(
            child: Text(
              value?.toString() ?? '-',
              style: const TextStyle(color: brown, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredCustomers;

    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        title: const Text(
          'Customer Management',
          style: TextStyle(color: brown, fontWeight: FontWeight.bold),
        ),
        backgroundColor: cream,
        elevation: 0,
        iconTheme: const IconThemeData(color: brown),
        actions: [
          IconButton(
            onPressed: _fetchCustomers,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: brown,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Total Customers',
                        style: TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${_customers.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 15),
                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search customer name or email...',
                    prefixIcon: const Icon(Icons.search, color: brown),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: brown))
                : _errorMessage != null
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_errorMessage!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: _fetchCustomers,
                          child: const Text('Try Again'),
                        ),
                      ],
                    ),
                  )
                : filtered.isEmpty
                ? const Center(child: Text('No customers found.'))
                : RefreshIndicator(
                    onRefresh: _fetchCustomers,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final customer = filtered[index];

                        return Card(
                          color: Colors.white,
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            leading: const CircleAvatar(
                              backgroundColor: Color(0xFFEFE1D3),
                              child: Icon(Icons.person, color: brown),
                            ),
                            title: Text(
                              customer['nama']?.toString() ?? '-',
                              style: const TextStyle(
                                color: brown,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(
                              customer['email']?.toString() ?? '-',
                            ),
                            trailing: const Icon(
                              Icons.chevron_right,
                              color: brown,
                            ),
                            onTap: () => _showDetail(customer),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
