
class OrderItemModel {
  final int id;
  final int productId;
  final int jumlah;
  final String hargaSatuan;
  final String subtotal;
  final String nama;
  final String gambar;

  OrderItemModel({
    required this.id,
    required this.productId,
    required this.jumlah,
    required this.hargaSatuan,
    required this.subtotal,
    required this.nama,
    required this.gambar,
  });

  factory OrderItemModel.fromJson(Map<String, dynamic> json) {
    return OrderItemModel(
      id: int.tryParse('${json['id']}') ?? 0,
      productId: int.tryParse('${json['productId']}') ?? 0,
      jumlah: int.tryParse('${json['jumlah']}') ?? 0,
      hargaSatuan: '${json['hargaSatuan'] ?? '0'}',
      subtotal: '${json['subtotal'] ?? '0'}',
      nama: '${json['nama'] ?? 'Produk'}',
      gambar: '${json['gambar'] ?? ''}',
    );
  }
}

class OrderPaymentModel {
  final String? paymentType;
  final String? transactionStatus;
  final String? refundStatus;

  OrderPaymentModel({
    this.paymentType,
    this.transactionStatus,
    this.refundStatus,
  });

  factory OrderPaymentModel.fromJson(Map<String, dynamic> json) {
    return OrderPaymentModel(
      paymentType: json['paymentType']?.toString(),
      transactionStatus: json['transactionStatus']?.toString(),
      refundStatus: json['refundStatus']?.toString(),
    );
  }
}

class OrderModel {
  final int id;
  final int customerId;
  final String totalHarga;
  final String status;
  final String? catatan;
  final DateTime? createdAt;
  final List<OrderItemModel> items;
  final OrderPaymentModel? payment;

  OrderModel({
    required this.id,
    required this.customerId,
    required this.totalHarga,
    required this.status,
    this.catatan,
    this.createdAt,
    required this.items,
    this.payment,
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final itemData = json['items'] as List? ?? [];

    return OrderModel(
      id: int.tryParse('${json['id']}') ?? 0,
      customerId: int.tryParse('${json['customerId']}') ?? 0,
      totalHarga: '${json['totalHarga'] ?? '0'}',
      status: '${json['status'] ?? 'menunggu'}',
      catatan: json['catatan']?.toString(),
      createdAt: DateTime.tryParse(
        json['createdAt']?.toString() ?? '',
      ),
      items: itemData.map((item) {
        return OrderItemModel.fromJson(
          Map<String, dynamic>.from(item),
        );
      }).toList(),
      payment: json['payment'] != null
          ? OrderPaymentModel.fromJson(
              Map<String, dynamic>.from(json['payment']),
            )
          : null,
    );
  }
}
