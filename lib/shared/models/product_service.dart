
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'product_model.dart';

class ProductService {
  static const String baseUrl =
      'http://localhost:5000/api/products';

  Future<Map<String, String>> _headers() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    return {
      if (token != null && token.isNotEmpty)
        'Authorization': 'Bearer $token',
    };
  }

  dynamic _decode(String body) {
    if (body.isEmpty) return null;

    try {
      return jsonDecode(body);
    } catch (_) {
      return body;
    }
  }

  String _errorMessage(int statusCode, String body) {
    final decoded = _decode(body);

    if (decoded is Map && decoded['message'] != null) {
      return decoded['message'].toString();
    }

    return 'Request gagal ($statusCode): $body';
  }

  Future<List<ProductModel>> getProducts() async {
    final response = await http.get(
      Uri.parse(baseUrl),
      headers: await _headers(),
    );

    if (response.statusCode == 200) {
      final decoded = _decode(response.body);

      final dynamic raw =
          decoded is List ? decoded : decoded['data'];

      if (raw is! List) {
        throw Exception('Format data produk tidak valid');
      }

      return raw
          .map((item) => ProductModel.fromJson(item))
          .toList();
    }

    throw Exception(
      _errorMessage(response.statusCode, response.body),
    );
  }

  Future<void> createProduct({
    required String nama,
    required int categoryId,
    required String deskripsi,
    required String harga,
    required int stok,
    required XFile? image,
  }) async {
    if (image == null) {
      throw Exception('Gambar produk wajib dipilih');
    }

    await _sendProduct(
      method: 'POST',
      nama: nama,
      categoryId: categoryId,
      deskripsi: deskripsi,
      harga: harga,
      stok: stok,
      image: image,
    );
  }

  Future<void> updateProduct({
    required int id,
    required String nama,
    required int categoryId,
    required String deskripsi,
    required String harga,
    required int stok,
    required XFile? image,
  }) async {
    await _sendProduct(
      method: 'PUT',
      id: id,
      nama: nama,
      categoryId: categoryId,
      deskripsi: deskripsi,
      harga: harga,
      stok: stok,
      image: image,
    );
  }

  Future<void> _sendProduct({
    required String method,
    int? id,
    required String nama,
    required int categoryId,
    required String deskripsi,
    required String harga,
    required int stok,
    XFile? image,
  }) async {
    final uri = Uri.parse(
      id == null ? baseUrl : '$baseUrl/$id',
    );

    final request = http.MultipartRequest(method, uri);

    request.headers.addAll(await _headers());

    request.fields.addAll({
      'nama': nama,
      'categoryId': categoryId.toString(),
      'deskripsi': deskripsi,
      'harga': harga,
      'stok': stok.toString(),
    });

    if (image != null) {
      final bytes = await image.readAsBytes();

      request.files.add(
        http.MultipartFile.fromBytes(
          'gambar',
          bytes,
          filename: image.name,
          contentType: MediaType('image', _getImageExtension(image.name)),
        ),
      );
    }

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    final success = method == 'POST'
        ? response.statusCode == 200 || response.statusCode == 201
        : response.statusCode == 200;

    if (!success) {
      throw Exception(
        _errorMessage(response.statusCode, response.body),
      );
    }
  }

  String _getImageExtension(String filename) {
    final extension = filename.split('.').last.toLowerCase();

    if (extension == 'jpg') return 'jpeg';
    if (extension == 'png') return 'png';
    if (extension == 'webp') return 'webp';

    return 'jpeg';
  }

  Future<void> deleteProduct(int id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/$id'),
      headers: await _headers(),
    );

    if (response.statusCode != 200 &&
        response.statusCode != 204) {
      throw Exception(
        _errorMessage(response.statusCode, response.body),
      );
    }
  }
}
