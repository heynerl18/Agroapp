class Receipt {
  final String imagePath;
  final String paymentMethod;
  final DateTime date;

  Receipt({
    required this.imagePath,
    required this.paymentMethod,
    required this.date,
  });

  Map<String, dynamic> toJson() => {
    'imagePath': imagePath,
    'paymentMethod': paymentMethod,
    'date': date.toIso8601String(),
  };

  factory Receipt.fromJson(Map<String, dynamic> json) => Receipt(
    imagePath: json['imagePath'],
    paymentMethod: json['paymentMethod'],
    date: DateTime.parse(json['date']),
  );
}
