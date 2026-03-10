import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

class BudgetModel extends Equatable {
  final double limit;
  final double spent;
  final DateTime updatedAt;

  const BudgetModel({
    required this.limit,
    required this.spent,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'budgetLimit': limit,
      'spent': spent,
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  factory BudgetModel.fromMap(Map<String, dynamic>? data) {
    final map = data ?? {};
    return BudgetModel(
      limit: (map['budgetLimit'] as num?)?.toDouble() ?? 0,
      spent: (map['spent'] as num?)?.toDouble() ?? 0,
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  BudgetModel copyWith({double? limit, double? spent, DateTime? updatedAt}) {
    return BudgetModel(
      limit: limit ?? this.limit,
      spent: spent ?? this.spent,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [limit, spent, updatedAt];
}
