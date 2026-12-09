
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AdminCategoriesScreen extends StatefulWidget {
  const AdminCategoriesScreen({super.key});

  @override
  State<AdminCategoriesScreen> createState() =>
      _AdminCategoriesScreenState();
}

class _AdminCategoriesScreenState extends State<AdminCategoriesScreen> {
  static const Color brown = Color(0xFF75452F);
  static const Color cream = Color(0xFFF7F0E5);
  static const Color caramel = Color(0xFFD99A52);

  final String baseUrl = 'http://localhost:5000/api/categories';

  List<dynamic> categories = [];
  bool isLoading = true;
  String searchQuery = '';

  @override
  void initState() {
    super.initState();
    fetchCategories();
  }

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  Future<Map<String, String>> getHeaders({
    bool withAuth = true,
  }) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
    };

    if (withAuth) {
      final token = await getToken();
      if (token != null) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    return headers;
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> fetchCategories() async {
    setState(() => isLoading = true);

    try {
      final response = await http.get(
        Uri.parse(baseUrl),
        headers: await getHeaders(withAuth: false),
      );

      final result = jsonDecode(response.body);

      if (response.statusCode == 200) {
        setState(() {
          categories = result['data'] ?? [];
        });
      } else {
        showMessage(result['message'] ?? 'Gagal mengambil kategori.');
      }
    } catch (e) {
      showMessage('Tidak dapat terhubung ke server.');
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> saveCategory({
    int? id,
    required String nama,
    required String deskripsi,
  }) async {
    try {
      final isEdit = id != null;

      final uri = isEdit
          ? Uri.parse('$baseUrl/$id')
          : Uri.parse(baseUrl);

      final response = isEdit
          ? await http.put(
              uri,
              headers: await getHeaders(),
              body: jsonEncode({
                'nama': nama,
                'deskripsi': deskripsi,
              }),
            )
          : await http.post(
              uri,
              headers: await getHeaders(),
              body: jsonEncode({
                'nama': nama,
                'deskripsi': deskripsi,
              }),
            );

      final result = jsonDecode(response.body);

      if (response.statusCode == 200 ||
          response.statusCode == 201) {
        showMessage(result['message'] ?? 'Kategori berhasil disimpan.');
        await fetchCategories();
      } else {
        showMessage(result['message'] ?? 'Gagal menyimpan kategori.');
      }
    } catch (e) {
      showMessage('Terjadi kesalahan saat menyimpan kategori.');
    }
  }

  Future<void> deleteCategory(int id) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/$id'),
        headers: await getHeaders(),
      );

      final result = jsonDecode(response.body);

      if (response.statusCode == 200) {
        showMessage(result['message'] ?? 'Kategori berhasil dihapus.');
        await fetchCategories();
      } else {
        showMessage(result['message'] ?? 'Gagal menghapus kategori.');
      }
    } catch (e) {
      showMessage('Terjadi kesalahan saat menghapus kategori.');
    }
  }

  void showCategoryForm({Map<String, dynamic>? category}) {
    final namaController = TextEditingController(
      text: category?['nama']?.toString() ?? '',
    );

    final deskripsiController = TextEditingController(
      text: category?['deskripsi']?.toString() ?? '',
    );

    final isEdit = category != null;

    showDialog(
      context: context,
      builder: (dialogContext) {
        bool isSaving = false;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: cream,
              title: Text(
                isEdit ? 'Edit Kategori' : 'Tambah Kategori',
                style: const TextStyle(
                  color: brown,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: namaController,
                      decoration: InputDecoration(
                        labelText: 'Nama Kategori',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: deskripsiController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: 'Deskripsi',
                        hintText: 'Masukkan deskripsi kategori',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: brown,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: isSaving
                      ? null
                      : () async {
                          final nama = namaController.text.trim();

                          if (nama.isEmpty) {
                            showMessage('Nama kategori wajib diisi.');
                            return;
                          }

                          setDialogState(() => isSaving = true);

                          await saveCategory(
                            id: category == null
                                ? null
                                : int.tryParse(
                                    category['id'].toString(),
                                  ),
                            nama: nama,
                            deskripsi: deskripsiController.text.trim(),
                          );

                          if (dialogContext.mounted) {
                            Navigator.pop(dialogContext);
                          }
                        },
                  child: isSaving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void confirmDelete(Map<String, dynamic> category) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Kategori?'),
          content: Text(
            'Yakin ingin menghapus kategori "${category['nama']}"?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(dialogContext);

                final id = int.tryParse(category['id'].toString());
                if (id != null) {
                  deleteCategory(id);
                }
              },
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredCategories = categories.where((category) {
      final nama = category['nama']?.toString().toLowerCase() ?? '';
      return nama.contains(searchQuery.toLowerCase());
    }).toList();

    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        backgroundColor: brown,
        foregroundColor: Colors.white,
        title: const Text(
          'Manajemen Kategori',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: fetchCategories,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: brown,
        foregroundColor: Colors.white,
        onPressed: () => showCategoryForm(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Kategori'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              onChanged: (value) {
                setState(() => searchQuery = value);
              },
              decoration: InputDecoration(
                hintText: 'Cari kategori...',
                prefixIcon: const Icon(Icons.search, color: brown),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: brown),
                  )
                : filteredCategories.isEmpty
                    ? const Center(
                        child: Text(
                          'Belum ada kategori.',
                          style: TextStyle(
                            color: brown,
                            fontSize: 16,
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: fetchCategories,
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(
                            16, 0, 16, 90,
                          ),
                          itemCount: filteredCategories.length,
                          itemBuilder: (context, index) {
                            final category =
                                Map<String, dynamic>.from(
                              filteredCategories[index],
                            );

                            return Card(
                              color: Colors.white,
                              elevation: 2,
                              margin: const EdgeInsets.only(bottom: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: ListTile(
                                contentPadding: const EdgeInsets.all(14),
                                leading: CircleAvatar(
                                  backgroundColor: caramel.withOpacity(0.2),
                                  child: const Icon(
                                    Icons.category,
                                    color: brown,
                                  ),
                                ),
                                title: Text(
                                  category['nama']?.toString() ?? '-',
                                  style: const TextStyle(
                                    color: brown,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                subtitle: Text(
                                  category['deskripsi']?.toString().isNotEmpty == true
                                      ? category['deskripsi'].toString()
                                      : 'Tidak ada deskripsi',
                                ),
                                trailing: PopupMenuButton<String>(
                                  onSelected: (value) {
                                    if (value == 'edit') {
                                      showCategoryForm(
                                        category: category,
                                      );
                                    } else if (value == 'delete') {
                                      confirmDelete(category);
                                    }
                                  },
                                  itemBuilder: (context) => const [
                                    PopupMenuItem(
                                      value: 'edit',
                                      child: Row(
                                        children: [
                                          Icon(Icons.edit, size: 20),
                                          SizedBox(width: 8),
                                          Text('Edit'),
                                        ],
                                      ),
                                    ),
                                    PopupMenuItem(
                                      value: 'delete',
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.delete,
                                            color: Colors.red,
                                            size: 20,
                                          ),
                                          SizedBox(width: 8),
                                          Text('Hapus'),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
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
