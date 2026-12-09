import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../auth/screens/login_screen.dart';
import '../services/cart_service.dart';
import 'customer_order_history_screen.dart';

class CustomerProfileScreen extends StatefulWidget {
  const CustomerProfileScreen({super.key});

  @override
  State<CustomerProfileScreen> createState() => _CustomerProfileScreenState();
}

class _CustomerProfileScreenState extends State<CustomerProfileScreen> {
  static const Color brown = Color(0xFF75452F);
  static const Color caramel = Color(0xFFD99A52);
  static const Color cream = Color(0xFFF7F0E5);

  final ImagePicker _picker = ImagePicker();

  String _nama = 'Pelanggan Jeje Bakery';
  String _email = 'Email belum tersedia';

  Uint8List? _profilePhoto;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  // Membaca data akun dari SharedPreferences dan JWT.
  Map<String, dynamic>? _decodeToken(String? token) {
    if (token == null || token.isEmpty) return null;

    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;

      final payload = base64Url.normalize(parts[1]);
      final decoded = utf8.decode(base64Url.decode(payload));
      final data = jsonDecode(decoded);

      if (data is Map<String, dynamic>) return data;
    } catch (_) {
      return null;
    }

    return null;
  }

  Future<void> _loadProfile() async {
    final prefs = await SharedPreferences.getInstance();

    final savedPhoto = prefs.getString('customer_profile_photo');
    final token = prefs.getString('token');
    final jwtData = _decodeToken(token);

    String readFirstString(List<String> keys) {
      for (final key in keys) {
        final value = prefs.getString(key);
        if (value != null && value.trim().isNotEmpty) {
          return value.trim();
        }
      }
      return '';
    }

    final savedName = readFirstString([
      'customer_nama',
      'nama',
      'name',
      'user_name',
    ]);

    final savedEmail = readFirstString([
      'customer_email',
      'email',
      'user_email',
      'userEmail',
    ]);

    final tokenName =
        jwtData?['nama'] ?? jwtData?['name'] ?? jwtData?['username'];

    final tokenEmail = jwtData?['email'] ?? jwtData?['userEmail'];

    if (!mounted) return;

    setState(() {
      if (savedName.isNotEmpty) {
        _nama = savedName;
      } else if (tokenName is String && tokenName.isNotEmpty) {
        _nama = tokenName;
      }

      if (savedEmail.isNotEmpty) {
        _email = savedEmail;
      } else if (tokenEmail is String && tokenEmail.isNotEmpty) {
        _email = tokenEmail;
      }

      if (savedPhoto != null && savedPhoto.isNotEmpty) {
        try {
          _profilePhoto = base64Decode(savedPhoto);
        } catch (_) {
          _profilePhoto = null;
        }
      }

      _isLoading = false;
    });
  }

  Future<void> _changePhoto() async {
    try {
      final image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 75,
        maxWidth: 800,
      );

      if (image == null) return;

      final bytes = await image.readAsBytes();
      final prefs = await SharedPreferences.getInstance();

      await prefs.setString('customer_profile_photo', base64Encode(bytes));

      if (!mounted) return;

      setState(() {
        _profilePhoto = bytes;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal mengganti foto: $e')));
    }
  }

  Future<void> _removePhoto() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('customer_profile_photo');

    if (!mounted) return;

    setState(() {
      _profilePhoto = null;
    });
  }

  void _showPhotoOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: cream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Foto Profil',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: brown,
                  ),
                ),
                ListTile(
                  leading: const Icon(
                    Icons.photo_library_outlined,
                    color: brown,
                  ),
                  title: const Text('Pilih dari Galeri'),
                  onTap: () {
                    Navigator.pop(context);
                    _changePhoto();
                  },
                ),
                if (_profilePhoto != null)
                  ListTile(
                    leading: const Icon(
                      Icons.delete_outline,
                      color: Colors.red,
                    ),
                    title: const Text(
                      'Hapus Foto Profil',
                      style: TextStyle(color: Colors.red),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      _removePhoto();
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _editAccount() async {
    final namaController = TextEditingController(text: _nama);
    final emailController = TextEditingController(
      text: _email == 'Email belum tersedia' ? '' : _email,
    );

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: cream,
          title: const Text(
            'Informasi Akun',
            style: TextStyle(color: brown, fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: namaController,
                decoration: const InputDecoration(labelText: 'Nama Lengkap'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: caramel,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                if (namaController.text.trim().isEmpty ||
                    emailController.text.trim().isEmpty) {
                  return;
                }

                Navigator.pop(dialogContext, true);
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );

    if (result == true) {
      final nama = namaController.text.trim();
      final email = emailController.text.trim();

      final prefs = await SharedPreferences.getInstance();

      await prefs.setString('customer_nama', nama);
      await prefs.setString('customer_email', email);

      if (!mounted) return;

      setState(() {
        _nama = nama;
        _email = email;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informasi akun berhasil disimpan.')),
      );
    }

    namaController.dispose();
    emailController.dispose();
  }

  void _openOrderHistory() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CustomerOrderHistoryScreen()),
    );
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: cream,
        title: const Text('Logout'),
        content: const Text('Apakah kamu yakin ingin keluar?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');

    CartService.instance.clear();

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  Widget _buildMenu({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      leading: Icon(icon, color: brown, size: 25),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 15,
          color: Color(0xFF332820),
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 12, color: Colors.black54),
      ),
      trailing: const Icon(Icons.chevron_right, color: brown),
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: caramel));
    }

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Profil Saya',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: brown,
              ),
            ),

            const SizedBox(height: 30),

            Center(
              child: Column(
                children: [
                  Container(
                    width: 115,
                    height: 115,
                    decoration: const BoxDecoration(
                      color: caramel,
                      shape: BoxShape.circle,
                    ),
                    child: ClipOval(
                      child: _profilePhoto != null
                          ? Image.memory(_profilePhoto!, fit: BoxFit.cover)
                          : const Icon(
                              Icons.person,
                              size: 65,
                              color: Colors.white,
                            ),
                    ),
                  ),

                  const SizedBox(height: 15),

                  Text(
                    _nama,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: brown,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    _email,
                    style: const TextStyle(fontSize: 13, color: Colors.black54),
                  ),

                  TextButton.icon(
                    onPressed: _showPhotoOptions,
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: const Text('Ubah Foto'),
                    style: TextButton.styleFrom(foregroundColor: brown),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'Akun Saya',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: brown,
              ),
            ),

            const SizedBox(height: 8),

            Card(
              color: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: _buildMenu(
                icon: Icons.person_outline,
                title: 'Informasi Akun',
                subtitle: 'Kelola nama dan email akun',
                onTap: _editAccount,
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'Pesanan Saya',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: brown,
              ),
            ),

            const SizedBox(height: 8),

            Card(
              color: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: _buildMenu(
                icon: Icons.receipt_long_outlined,
                title: 'Riwayat Pesanan',
                subtitle: 'Lihat semua transaksi kamu',
                onTap: _openOrderHistory,
              ),
            ),

            const SizedBox(height: 30),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                onPressed: _logout,
                icon: const Icon(Icons.logout, color: Colors.red),
                label: const Text(
                  'Logout',
                  style: TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.red),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
