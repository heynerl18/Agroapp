import 'dart:convert';

class MonthlyCost {
  final String month;
  final double marketing;
  final double engineering;
  final double design;
  final double sales;


  MonthlyCost({
    required this.month,
    required this.marketing,
    required this.engineering,
    required this.design,
    required this.sales,
  });


  double get total => marketing + engineering + design + sales;

  Map<String, dynamic> toMap() {
    return {
      'month': month,
      'marketing': marketing,
      'engineering': engineering,
      'design': design,
      'sales': sales,
    };
  }

  factory MonthlyCost.fromMap(Map<String, dynamic> map) {
    return MonthlyCost(
      month: map['month'],
      marketing: (map['marketing'] as num).toDouble(),
      engineering: (map['engineering'] as num).toDouble(),
      design: (map['design'] as num).toDouble(),
      sales: (map['sales'] as num).toDouble(),
    );
  }

  String toJson() => json.encode(toMap());

  factory MonthlyCost.fromJson(String source) =>
      MonthlyCost.fromMap(json.decode(source));
}
