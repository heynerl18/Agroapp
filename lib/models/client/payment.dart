import 'dart:convert';

class Payment {
  final String id;
  final String orderId;
  final DateTime date;
  final double amount;
  final String method;
  final String receiptPath;

  Payment({
    required this.id,
    required this.orderId,
    required this.date,
    required this.amount,
    required this.method,
    required this.receiptPath,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'orderId': orderId,
      'date': date.toIso8601String(),
      'amount': amount,
      'method': method,
      'receiptPath': receiptPath,
    };
  }

  factory Payment.fromMap(Map<String, dynamic> map) {
    return Payment(
      id: map['id'],
      orderId: map['orderId'],
      date: DateTime.parse(map['date']),
      amount: (map['amount'] ?? 0).toDouble(),
      method: map['method'],
      receiptPath: map['receiptPath'],
    );
  }

  String toJson() => json.encode(toMap());

  factory Payment.fromJson(String source) => Payment.fromMap(json.decode(source));

  static String toJsonList(List<Payment> payments) {
    return json.encode(payments.map((p) => p.toMap()).toList());
  }

  static List<Payment> fromJsonList(String jsonString) {
    final decoded = json.decode(jsonString) as List<dynamic>;
    return decoded.map((e) => Payment.fromMap(e)).toList();
  }
}
