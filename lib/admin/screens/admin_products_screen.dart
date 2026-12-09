import 'dart:typed_data';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../../shared/models/product_model.dart';
import '../../shared/models/product_service.dart';

class AdminProductsScreen extends StatefulWidget {
  const AdminProductsScreen({super.key});

  @override
  State<AdminProductsScreen> createState() => _AdminProductsScreenState();
}

class _AdminProductsScreenState extends State<AdminProductsScreen> {
  static const Color brown = Color(0xFF75452F);
  static const Color cream = Color(0xFFF7F0E5);
  static const Color caramel = Color(0xFFD99A52);

  final ProductService _service = ProductService();
  final ImagePicker _picker = ImagePicker();

  final String categoryUrl = 'http://localhost:5000/api/categories';

  late Future<List<ProductModel>> _productsFuture;

  List<dynamic> _categories = [];

  String _search = '';
  bool _loadingCategories = false;

  @override
  void initState() {
    super.initState();
    _loadProducts();
    _fetchCategories();
  }

  void _loadProducts() {
    _productsFuture = _service.getProducts();
  }

  Future<void> _refresh() async {
    setState(() {
      _loadProducts();
    });

    await Future.wait([
      _productsFuture.then((_) {}, onError: (_) {}),
      _fetchCategories(),
    ]);
  }

  void _message(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _fetchCategories() async {
    if (mounted) {
      setState(() => _loadingCategories = true);
    }

    try {
      final response = await http.get(Uri.parse(categoryUrl));

      final result = jsonDecode(response.body);

      if (response.statusCode == 200) {
        final data = result['data'];

        if (mounted) {
          setState(() {
            _categories = data is List ? data : [];
          });
        }
      } else {
        _message(result['message'] ?? 'Gagal mengambil kategori.');
      }
    } catch (e) {
      _message('Gagal terhubung ke server kategori.');
    } finally {
      if (mounted) {
        setState(() => _loadingCategories = false);
      }
    }
  }

  String _rupiah(String value) {
    final amount = double.tryParse(value) ?? 0;
    return 'Rp ${amount.toStringAsFixed(0)}';
  }

  Future<XFile?> _pickImage() async {
    try {
      return await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1200,
      );
    } catch (e) {
      _message('Gagal memilih gambar: $e');
      return null;
    }
  }

  Future<void> _showProductForm({ProductModel? product}) async {
    if (_categories.isEmpty) {
      await _fetchCategories();
    }

    if (!mounted) return;

    if (_categories.isEmpty) {
      _message('Buat kategori terlebih dahulu.');
      return;
    }

    final formKey = GlobalKey<FormState>();

    final nama = TextEditingController(text: product?.nama ?? '');
    final deskripsi = TextEditingController(text: product?.deskripsi ?? '');
    final harga = TextEditingController(text: product?.harga ?? '');
    final stok = TextEditingController(text: product?.stok.toString() ?? '');

    int? selectedCategoryId = product?.categoryId;

    // Pastikan kategori produk lama masih tersedia.
    if (selectedCategoryId != null &&
        !_categories.any(
          (category) =>
              int.tryParse(category['id'].toString()) == selectedCategoryId,
        )) {
      selectedCategoryId = null;
    }

    XFile? selectedImage;
    Uint8List? selectedImageBytes;
    bool saving = false;

    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          Future<void> chooseImage() async {
            final file = await _pickImage();
            if (file == null) return;

            final bytes = await file.readAsBytes();

            setDialogState(() {
              selectedImage = file;
              selectedImageBytes = bytes;
            });
          }

          return AlertDialog(
            title: Text(product == null ? 'Add Product' : 'Edit Product'),
            content: SizedBox(
              width: 420,
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _field(nama, 'Product name', required: true),

                      // DROPDOWN KATEGORI
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: DropdownButtonFormField<int>(
                          value: selectedCategoryId,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: 'Category',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          hint: Text(
                            _loadingCategories
                                ? 'Loading categories...'
                                : 'Select category',
                          ),
                          items: _categories.map((category) {
                            final id = int.parse(category['id'].toString());

                            return DropdownMenuItem<int>(
                              value: id,
                              child: Text(category['nama'].toString()),
                            );
                          }).toList(),
                          onChanged: saving
                              ? null
                              : (value) {
                                  setDialogState(() {
                                    selectedCategoryId = value;
                                  });
                                },
                          validator: (value) {
                            if (value == null) {
                              return 'Please select a category';
                            }
                            return null;
                          },
                        ),
                      ),

                      _field(deskripsi, 'Description', maxLines: 3),
                      _field(harga, 'Price', number: true, required: true),
                      _field(stok, 'Stock', integer: true, required: true),

                      const SizedBox(height: 8),

                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Product image',
                          style: TextStyle(
                            color: brown,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                      const SizedBox(height: 10),

                      Container(
                        width: double.infinity,
                        height: 170,
                        decoration: BoxDecoration(
                          color: cream,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.black12),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: selectedImageBytes != null
                            ? Image.memory(
                                selectedImageBytes!,
                                fit: BoxFit.cover,
                              )
                            : (product?.gambar.isNotEmpty ?? false)
                            ? Image.network(
                                product!.gambar,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const Icon(
                                  Icons.broken_image_outlined,
                                  size: 48,
                                  color: caramel,
                                ),
                              )
                            : const Icon(
                                Icons.image_outlined,
                                size: 48,
                                color: caramel,
                              ),
                      ),

                      const SizedBox(height: 10),

                      OutlinedButton.icon(
                        onPressed: saving ? null : chooseImage,
                        icon: const Icon(Icons.photo_library_outlined),
                        label: Text(
                          selectedImage == null
                              ? 'Choose from gallery'
                              : 'Change image',
                        ),
                      ),

                      if (product == null && selectedImage == null)
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Image is required',
                            style: TextStyle(color: Colors.red, fontSize: 12),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: saving
                    ? null
                    : () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: brown),
                onPressed: saving
                    ? null
                    : () async {
                        if (!formKey.currentState!.validate()) {
                          return;
                        }

                        if (product == null && selectedImage == null) {
                          _message('Pilih gambar produk terlebih dahulu.');
                          return;
                        }

                        setDialogState(() => saving = true);

                        try {
                          if (product == null) {
                            await _service.createProduct(
                              nama: nama.text.trim(),
                              categoryId: selectedCategoryId!,
                              deskripsi: deskripsi.text.trim(),
                              harga: harga.text.trim(),
                              stok: int.parse(stok.text.trim()),
                              image: selectedImage,
                            );
                          } else {
                            await _service.updateProduct(
                              id: product.id,
                              nama: nama.text.trim(),
                              categoryId: selectedCategoryId!,
                              deskripsi: deskripsi.text.trim(),
                              harga: harga.text.trim(),
                              stok: int.parse(stok.text.trim()),
                              image: selectedImage,
                            );
                          }

                          if (dialogContext.mounted) {
                            Navigator.pop(dialogContext, true);
                          }
                        } catch (e) {
                          setDialogState(() => saving = false);
                          _message(
                            e.toString().replaceFirst('Exception: ', ''),
                          );
                        }
                      },
                child: saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Save'),
              ),
            ],
          );
        },
      ),
    );

    nama.dispose();
    deskripsi.dispose();
    harga.dispose();
    stok.dispose();

    if (saved == true && mounted) {
      setState(_loadProducts);
      _message('Product saved successfully');
    }
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool number = false,
    bool integer = false,
    bool required = false,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: (number || integer)
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        ),
        validator: (value) {
          if (required && (value == null || value.trim().isEmpty)) {
            return '$label is required';
          }

          if (integer &&
              value != null &&
              value.trim().isNotEmpty &&
              int.tryParse(value.trim()) == null) {
            return 'Enter a whole number';
          }

          if (number &&
              value != null &&
              value.trim().isNotEmpty &&
              num.tryParse(value.trim()) == null) {
            return 'Enter a valid number';
          }

          return null;
        },
      ),
    );
  }

  Future<void> _deleteProduct(ProductModel product) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete product?'),
        content: Text('Delete ${product.nama}? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await _service.deleteProduct(product.id);
      if (!mounted) return;
      setState(_loadProducts);
      _message('Product deleted');
    } catch (e) {
      _message(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        backgroundColor: brown,
        foregroundColor: Colors.white,
        title: const Text(
          'Products',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(onPressed: _refresh, icon: const Icon(Icons.refresh)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: brown,
        foregroundColor: Colors.white,
        onPressed: () => _showProductForm(),
        icon: const Icon(Icons.add),
        label: const Text('Add Product'),
      ),
      body: FutureBuilder<List<ProductModel>>(
        future: _productsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: brown));
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.cloud_off_outlined,
                      size: 48,
                      color: brown,
                    ),
                    const SizedBox(height: 12),
                    Text('${snapshot.error}', textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: _refresh,
                      child: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            );
          }

          final all = snapshot.data ?? <ProductModel>[];
          final query = _search.toLowerCase().trim();

          final products = all
              .where((p) => p.nama.toLowerCase().contains(query))
              .toList();

          return RefreshIndicator(
            color: brown,
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: brown,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.inventory_2_outlined,
                        color: Colors.white,
                        size: 36,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Product Management',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '${all.length} products available',
                              style: const TextStyle(color: Colors.white70),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                TextField(
                  onChanged: (value) => setState(() => _search = value),
                  decoration: InputDecoration(
                    hintText: 'Search product name...',
                    prefixIcon: const Icon(Icons.search, color: brown),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (products.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 48),
                    child: Center(
                      child: Text(
                        'No products found',
                        style: TextStyle(
                          color: brown,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  )
                else
                  ...products.map(_productCard),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _productCard(ProductModel product) {
    return Card(
      color: Colors.white,
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 78,
                height: 78,
                child: product.gambar.isEmpty
                    ? const ColoredBox(
                        color: cream,
                        child: Icon(
                          Icons.bakery_dining,
                          size: 36,
                          color: caramel,
                        ),
                      )
                    : Image.network(
                        product.gambar,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const ColoredBox(
                          color: cream,
                          child: Icon(
                            Icons.broken_image_outlined,
                            color: caramel,
                          ),
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.nama,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: brown,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    _rupiah(product.harga),
                    style: const TextStyle(
                      color: brown,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    'Stock: ${product.stok}',
                    style: TextStyle(
                      color: product.stok > 0 ? Colors.black54 : Colors.red,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'edit') {
                  _showProductForm(product: product);
                } else if (value == 'delete') {
                  _deleteProduct(product);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit_outlined),
                      SizedBox(width: 8),
                      Text('Edit'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline, color: Colors.red),
                      SizedBox(width: 8),
                      Text('Delete'),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
