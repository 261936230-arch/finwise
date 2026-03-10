import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

class IncomeModel extends Equatable {
  final String id;
  final double amount;
  final String source;
  final DateTime date;
  final String type; // "salary" or "other"

  const IncomeModel({
    required this.id,
    required this.amount,
    required this.source,
    required this.date,
    required this.type,
  });

  Map<String, dynamic> toMap() {
    return {
      'amount': amount,
      'source': source,
      'date': Timestamp.fromDate(date),
      'type': type,
    };
  }

  factory IncomeModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return IncomeModel(
      id: doc.id,
      amount: (data['amount'] as num?)?.toDouble() ?? 0,
      source: data['source'] as String? ?? 'Other',
      date: (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      type: data['type'] as String? ?? 'other',
    );
  }

  IncomeModel copyWith({String? id, double? amount, String? source, DateTime? date, String? type}) {
    return IncomeModel(
      id: id ?? this.id,
      amount: amount ?? this.amount,
      source: source ?? this.source,
      date: date ?? this.date,
      type: type ?? this.type,
    );
  }

  @override
  List<Object?> get props => [id, amount, source, date, type];
}
