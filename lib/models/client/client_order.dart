import 'dart:convert';

class ClientOrder {
  final String id;
  final String clientEmail;
  final String clientPhone;
  final String productId;
  final int quantity;
  final String unit;
  final String date;
  final String productName;
  final double price;
  final String imageUrl;
  final double total;
  final String producerEmail;
  final String status;
  final String? producerStatus;

  ClientOrder({
    required this.id,
    required this.clientEmail,
    required this.clientPhone,
    required this.productId,
    required this.quantity,
    required this.unit,
    required this.date,
    required this.productName,
    required this.price,
    required this.imageUrl,
    required this.total,
    required this.producerEmail,
    required this.status,
    this.producerStatus
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'clientEmail': clientEmail,
      'clientPhone': clientPhone,
      'productId': productId,
      'quantity': quantity,
      'unit': unit,
      'date': date,
      'productName': productName,
      'price': price,
      'imageUrl': imageUrl,
      'total': total,
      'producerEmail': producerEmail,
      'status': status,
      'producerStatus': producerStatus,
    };
  }

  factory ClientOrder.fromMap(Map<String, dynamic> map) {
    return ClientOrder(
      id: map['id'] ?? '',
      clientEmail: map['clientEmail'] ?? '',
      clientPhone: map['clientPhone'] ?? '',
      productId: map['productId'] ?? '',
      quantity: map['quantity'] ?? 0,
      unit: map['unit'] ?? '',
      date: map['date'] ?? '',
      productName: map['productName'] ?? '',
      price: (map['price'] ?? 0).toDouble(),
      imageUrl: map['imageUrl'] ?? '',
      total: (map['total'] ?? 0).toDouble(),
      producerEmail: map['producerEmail'] ?? '',
      status: map['status'] ?? 'Pendiente',
      producerStatus: map['producerStatus'], // can be null
    );
  }

  String toJson() => json.encode(toMap());

  factory ClientOrder.fromJson(String source) => ClientOrder.fromMap(json.decode(source));

  // 🔹 Convertir lista de Orders a JSON
  static String toJsonList(List<ClientOrder> orders) {
    final mapped = orders.map((order) => order.toMap()).toList();
    return json.encode(mapped);
  }

  // 🔹 Crear lista de Orders desde JSON
  static List<ClientOrder> fromJsonList(String jsonString) {
    final decoded = json.decode(jsonString) as List<dynamic>;
    return decoded.map((e) => ClientOrder.fromMap(e)).toList();
  }

  ClientOrder copyWith({
    String? status,
    String? producerStatus,
  }) {
    return ClientOrder(
      id: id,
      clientEmail: clientEmail,
      clientPhone: clientPhone,
      productId: productId,
      quantity: quantity,
      unit: unit,
      date: date,
      productName: productName,
      price: price,
      imageUrl: imageUrl,
      total: total,
      producerEmail: producerEmail,
      status: status ?? this.status,
      producerStatus: producerStatus ?? this.producerStatus,
    );
  }
}
