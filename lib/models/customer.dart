import 'dart:convert';

class Customer {
  const Customer({
    this.id,
    required this.name,
    required this.phone,
    required this.contractNumber,
    required this.submissionDate,
    required this.limitAmount,
    required this.promo,
    required this.tenorMonths,
    required this.vas,
    required this.device,
    required this.createdAt,
  });

  final int? id;
  final String name;
  final String phone;
  final String contractNumber;
  final DateTime submissionDate;
  final int limitAmount;
  final String promo;
  final int tenorMonths;
  final List<String> vas;
  final String device;
  final DateTime createdAt;

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'phone': phone,
        'contract_number': contractNumber,
        'submission_date': _dateOnly(submissionDate),
        'limit_amount': limitAmount,
        'promo': promo,
        'tenor_months': tenorMonths,
        'vas_json': jsonEncode(vas),
        'device': device,
        'created_at': createdAt.toIso8601String(),
      };

  factory Customer.fromMap(Map<String, Object?> map) {
    final rawVas = map['vas_json'] as String? ?? '[]';
    List<String> vasValues;
    try {
      vasValues = (jsonDecode(rawVas) as List<dynamic>).cast<String>();
    } catch (_) {
      vasValues = rawVas.isEmpty ? [] : rawVas.split(',');
    }

    return Customer(
      id: map['id'] as int?,
      name: map['name'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      contractNumber: map['contract_number'] as String? ?? '',
      submissionDate: DateTime.tryParse(map['submission_date'] as String? ?? '') ?? DateTime.now(),
      limitAmount: (map['limit_amount'] as num?)?.toInt() ?? 0,
      promo: map['promo'] as String? ?? '',
      tenorMonths: (map['tenor_months'] as num?)?.toInt() ?? 0,
      vas: vasValues,
      device: map['device'] as String? ?? '',
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ?? DateTime.now(),
    );
  }

  int remainingMonthsAt(DateTime date) {
    var elapsed = (date.year - submissionDate.year) * 12 + date.month - submissionDate.month;
    final daysInTargetMonth = DateTime(date.year, date.month + 1, 0).day;
    final anniversaryDay = submissionDate.day < daysInTargetMonth ? submissionDate.day : daysInTargetMonth;
    if (date.day < anniversaryDay) elapsed -= 1;
    if (elapsed < 0) elapsed = 0;
    if (elapsed > tenorMonths) elapsed = tenorMonths;
    return (tenorMonths - elapsed).clamp(0, tenorMonths).toInt();
  }

  int get elapsedMonths => (tenorMonths - remainingMonthsAt(DateTime.now())).clamp(0, tenorMonths).toInt();

  static String _dateOnly(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}
