import 'dart:convert';

class AppUser {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String address;
  final String imageUrl;
  final String role;
  final bool? subscription;
  final double? latitude;
  final double? longitude;

  AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.address,
    required this.imageUrl,
    required this.role,
    this.subscription,
    this.latitude,
    this.longitude,
  });

  AppUser copyWith({
    String? id,
    String? name,
    String? email,
    String? phone,
    String? address,
    String? imageUrl,
    String? role,
    bool? subscription,
    double? latitude,
    double? longitude,
  }) {
    return AppUser(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      imageUrl: imageUrl ?? this.imageUrl,
      role: role ?? this.role,
      subscription: subscription ?? this.subscription,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
    );
  }

  factory AppUser.fromMap(Map<String, dynamic> map) {
    return AppUser(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      phone: map['phone'] ?? '',
      address: map['address'] ?? '',
      imageUrl: map['imageUrl'] ?? '',
      role: map['role'] ?? '',
      subscription: map['subscription'],
      latitude: map['latitude']?.toDouble(),
      longitude: map['longitude']?.toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    final Map<String, dynamic> data = {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'address': address,
      'imageUrl': imageUrl,
      'role': role,
    };

    if (role == 'Productor') {
      data['subscription'] = subscription ?? false;

      if(latitude != null && longitude != null){
        data['latitude'] = latitude;
        data['longitude'] = longitude;
      }
    }

    return data;
  }

  // Method of Utilities
  bool get isProducer => role == 'Productor';
  bool get isAdmin => role == 'Administrador';
  bool get isClient => role == 'Cliente';

  // Check if the producer has active subscription
  bool get hasActiveSubscription => isProducer && (subscription ?? false);

  // Check if user has location data (solo relevante para Productores)
  bool get hasLocation => isProducer && latitude != null && longitude != null;

  static List<AppUser> fromJsonList(String jsonString) {
    final List<dynamic> decoded = jsonDecode(jsonString);
    return decoded
        .map((e) => AppUser.fromMap(Map<String, dynamic>.from(e)))
        .toList();
  }

  static String toJsonList(List<AppUser> list) {
    final List<Map<String, dynamic>> mapped =
    list.map((e) => e.toMap()).toList();
    return jsonEncode(mapped);
  }

  @override
  String toString() {
    return 'AppUser{id: $id, name: $name, role: $role, subscription: $subscription, location: ${hasLocation ? "($latitude, $longitude)" : "No location"}}';
  }
}