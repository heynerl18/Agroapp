import 'dart:convert';

class Product {
  final String id;
  final String name;
  final String description;
  final double price;
  final String unit;
  final String category;
  final String imageUrl;
  final String producerEmail;

  Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.unit,
    required this.category,
    required this.imageUrl,
    required this.producerEmail,
  });

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      price: (map['price'] is int)
          ? (map['price'] as int).toDouble()
          : (map['price'] ?? 0.0).toDouble(),
      unit: map['unit'],
      category: map['category'] ?? '',
      imageUrl: map['imageUrl'] ?? '',
      producerEmail: map['producerEmail'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'price': price,
      'unit': unit,
      'category': category,
      'imageUrl': imageUrl,
      'producerEmail': producerEmail
    };
  }

  static List<Product> fromJsonList(String jsonString) {
    final List<dynamic> decoded = jsonDecode(jsonString);
    return decoded.map((e) => Product.fromMap(Map<String, dynamic>.from(e))).toList();
  }

  static String toJsonList(List<Product> list) {
    final List<Map<String, dynamic>> mapped = list.map((e) => e.toMap()).toList();
    return jsonEncode(mapped);
  }
}
