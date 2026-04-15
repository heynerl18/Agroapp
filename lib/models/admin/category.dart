import 'dart:convert';

class Category {
  final String id;
  final String name;
  final String imageUrl;

  Category({
    required this.id,
    required this.name,
    required this.imageUrl,
  });

  factory Category.fromMap(Map<String, dynamic> map) {
    return Category(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      imageUrl: map['imageUrl'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'imageUrl': imageUrl,
    };
  }

  static List<Category> fromJsonList(String jsonString) {
    final List decoded = json.decode(jsonString);
    return decoded.map((e) => Category.fromMap(Map<String, dynamic>.from(e))).toList();
  }

  static String toJsonList(List<Category> list) {
    final List<Map<String, dynamic>> mapped = list.map((e) => e.toMap()).toList();
    return json.encode(mapped);
  }
}
