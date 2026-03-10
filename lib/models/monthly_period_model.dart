/// Represents a monthly period for tracking financial data.
///
/// Each period tracks:
/// - The month/year it represents
/// - Monthly salary auto-credited
/// - Budget limit for the month
/// - Archived status (whether data is from past months)
library;

import 'package:cloud_firestore/cloud_firestore.dart';

class MonthlyPeriodModel {
  final String id; // Format: "YYYY-MM"
  final int year;
  final int month;
  final double monthlySalary; // Salary to be auto-credited
  final double budgetLimit;
  final DateTime periodStart;
  final DateTime periodEnd;
  final bool isArchived; // True for past months

  const MonthlyPeriodModel({
    required this.id,
    required this.year,
    required this.month,
    required this.monthlySalary,
    required this.budgetLimit,
    required this.periodStart,
    required this.periodEnd,
    this.isArchived = false,
  });

  /// Creates a period for the current month
  factory MonthlyPeriodModel.forCurrentMonth({
    required double monthlySalary,
    required double budgetLimit,
  }) {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, 1);
    final end = DateTime(now.year, now.month + 1, 1).subtract(const Duration(seconds: 1));
    
    return MonthlyPeriodModel(
      id: '${now.year}-${now.month.toString().padLeft(2, '0')}',
      year: now.year,
      month: now.month,
      monthlySalary: monthlySalary,
      budgetLimit: budgetLimit,
      periodStart: start,
      periodEnd: end,
      isArchived: false,
    );
  }

  /// Creates a period for a specific month/year
  factory MonthlyPeriodModel.forMonth({
    required int year,
    required int month,
    required double monthlySalary,
    required double budgetLimit,
    bool isArchived = false,
  }) {
    final start = DateTime(year, month, 1);
    final end = DateTime(year, month + 1, 1).subtract(const Duration(seconds: 1));
    
    return MonthlyPeriodModel(
      id: '$year-${month.toString().padLeft(2, '0')}',
      year: year,
      month: month,
      monthlySalary: monthlySalary,
      budgetLimit: budgetLimit,
      periodStart: start,
      periodEnd: end,
      isArchived: isArchived,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'year': year,
      'month': month,
      'monthlySalary': monthlySalary,
      'budgetLimit': budgetLimit,
      'periodStart': Timestamp.fromDate(periodStart),
      'periodEnd': Timestamp.fromDate(periodEnd),
      'isArchived': isArchived,
    };
  }

  factory MonthlyPeriodModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return MonthlyPeriodModel(
      id: doc.id,
      year: data['year'] as int? ?? DateTime.now().year,
      month: data['month'] as int? ?? DateTime.now().month,
      monthlySalary: (data['monthlySalary'] as num?)?.toDouble() ?? 0.0,
      budgetLimit: (data['budgetLimit'] as num?)?.toDouble() ?? 50000.0,
      periodStart: (data['periodStart'] as Timestamp?)?.toDate() ?? DateTime.now(),
      periodEnd: (data['periodEnd'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isArchived: data['isArchived'] as bool? ?? false,
    );
  }

  MonthlyPeriodModel copyWith({
    String? id,
    int? year,
    int? month,
    double? monthlySalary,
    double? budgetLimit,
    DateTime? periodStart,
    DateTime? periodEnd,
    bool? isArchived,
  }) {
    return MonthlyPeriodModel(
      id: id ?? this.id,
      year: year ?? this.year,
      month: month ?? this.month,
      monthlySalary: monthlySalary ?? this.monthlySalary,
      budgetLimit: budgetLimit ?? this.budgetLimit,
      periodStart: periodStart ?? this.periodStart,
      periodEnd: periodEnd ?? this.periodEnd,
      isArchived: isArchived ?? this.isArchived,
    );
  }

  /// Check if this period is the current month
  bool get isCurrentMonth {
    final now = DateTime.now();
    return year == now.year && month == now.month;
  }

  /// Get a user-friendly display string (e.g., "December 2025")
  String get displayName {
    const months = [
      '', 'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return '${months[month]} $year';
  }
}
