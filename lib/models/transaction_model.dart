import 'package:cloud_firestore/cloud_firestore.dart';

/// Unified transaction model (income/expense) with category support.
class TransactionModel {
  final String id;
  final String type; // 'income' | 'expense'
  final double amount;
  final DateTime date;
  final String categoryId;
  final String? note;

  const TransactionModel({
    required this.id,
    required this.type,
    required this.amount,
    required this.date,
    required this.categoryId,
    this.note,
  });

  TransactionModel copyWith({
    String? id,
    String? type,
    double? amount,
    DateTime? date,
    String? categoryId,
    String? note,
  }) => TransactionModel(
        id: id ?? this.id,
        type: type ?? this.type,
        amount: amount ?? this.amount,
        date: date ?? this.date,
        categoryId: categoryId ?? this.categoryId,
        note: note ?? this.note,
      );

  factory TransactionModel.fromJson(Map<String, dynamic> json, {String? id}) {
    final ts = json['date'];
    DateTime dt;
    if (ts is Timestamp) {
      dt = ts.toDate();
    } else if (ts is int) {
      dt = DateTime.fromMillisecondsSinceEpoch(ts);
    } else {
      dt = DateTime.now();
    }

    return TransactionModel(
      id: id ?? (json['id'] as String? ?? ''),
      type: (json['type'] as String? ?? 'expense'),
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      date: dt,
      categoryId: (json['categoryId'] as String?) ?? 'misc',
      note: json['note'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'type': type,
        'amount': amount,
        'date': Timestamp.fromDate(date),
        'categoryId': categoryId,
        if (note != null) 'note': note,
      };
}
