class ProductModel {
  final int id;
  final int categoryId;
  final String nama;
  final String deskripsi;
  final String harga;
  final int stok;
  final String gambar;

  ProductModel({
    required this.id,
    required this.categoryId,
    required this.nama,
    required this.deskripsi,
    required this.harga,
    required this.stok,
    required this.gambar,
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      id: int.tryParse(json['id'].toString()) ?? 0,
      categoryId: int.tryParse(json['categoryId'].toString()) ?? 0,
      nama: json['nama']?.toString() ?? '',
      deskripsi: json['deskripsi']?.toString() ?? '',
      harga: json['harga']?.toString() ?? '0',
      stok: int.tryParse(json['stok'].toString()) ?? 0,
      gambar: json['gambar']?.toString() ?? '',
    );
  }
}
