import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

class ExpenseModel extends Equatable {
  final String id;
  final double amount;
  final String category;
  final String note;
  final DateTime date;
  final String location;
  final String currency;
  final String receiptUrl;

  const ExpenseModel({
    required this.id,
    required this.amount,
    required this.category,
    required this.note,
    required this.date,
    this.location = '',
    this.currency = 'PKR',
    this.receiptUrl = '',
  });

  ExpenseModel copyWith({
    String? id,
    double? amount,
    String? category,
    String? note,
    DateTime? date,
    String? location,
    String? currency,
    String? receiptUrl,
  }) {
    return ExpenseModel(
      id: id ?? this.id,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      note: note ?? this.note,
      date: date ?? this.date,
      location: location ?? this.location,
      currency: currency ?? this.currency,
      receiptUrl: receiptUrl ?? this.receiptUrl,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'amount': amount,
      'category': category,
      'note': note,
      'date': Timestamp.fromDate(date),
      'location': location,
      'currency': currency,
      'receiptUrl': receiptUrl,
    };
  }

  factory ExpenseModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return ExpenseModel(
      id: doc.id,
      amount: (data['amount'] as num?)?.toDouble() ?? 0,
      category: data['category'] as String? ?? 'Other',
      note: data['note'] as String? ?? '',
      date: (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      location: data['location'] as String? ?? '',
      currency: data['currency'] as String? ?? 'PKR',
      receiptUrl: data['receiptUrl'] as String? ?? '',
    );
  }

  @override
  List<Object?> get props => [id, amount, category, note, date, location, currency, receiptUrl];
}
