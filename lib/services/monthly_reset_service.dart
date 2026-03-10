/// Service for managing monthly resets, auto-crediting salary,
/// and archiving historical data.
///
/// Features:
/// - Automatically detect new month and credit salary
/// - Archive previous month's data
/// - Reset budget tracking for new month
/// - Maintain historical data for 1 year
library;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/monthly_period_model.dart';
import '../models/income_model.dart';

class MonthlyResetService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Singleton pattern
  static final MonthlyResetService instance = MonthlyResetService._();
  MonthlyResetService._();

  /// Check if a new month has started and perform reset if needed
  Future<void> checkAndPerformMonthlyReset(String userId) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (!userDoc.exists) return;

      final userData = userDoc.data() ?? {};
      final lastResetMonth = userData['lastResetMonth'] as String?;
      final monthlySalary = (userData['monthlySalary'] as num?)?.toDouble() ?? 0.0;
      final monthlyBudget = (userData['monthlyBudget'] as num?)?.toDouble() ?? 50000.0;

      final now = DateTime.now();
      final currentPeriodId = '${now.year}-${now.month.toString().padLeft(2, '0')}';

      // Check if we need to perform a reset
      if (lastResetMonth == null || lastResetMonth != currentPeriodId) {
        debugPrint('[MonthlyReset] New month detected! Performing reset for $currentPeriodId');
        
        // Archive previous month if it exists
        if (lastResetMonth != null) {
          await _archivePreviousMonth(userId, lastResetMonth);
        }

        // Create current period record
        await _createCurrentPeriod(userId, currentPeriodId, monthlySalary, monthlyBudget);

        // Auto-credit monthly salary
        if (monthlySalary > 0) {
          await _creditMonthlySalary(userId, monthlySalary);
        }

        // Update last reset month
        await userDoc.reference.update({
          'lastResetMonth': currentPeriodId,
          'lastResetDate': FieldValue.serverTimestamp(),
        });

        debugPrint('[MonthlyReset] Monthly reset completed successfully');
      } else {
        debugPrint('[MonthlyReset] Already reset for current month');
      }
    } catch (e) {
      debugPrint('[MonthlyReset] Error during monthly reset: $e');
    }
  }

  /// Archive the previous month's period
  Future<void> _archivePreviousMonth(String userId, String periodId) async {
    try {
      final periodDoc = _firestore
          .collection('users')
          .doc(userId)
          .collection('periods')
          .doc(periodId);

      await periodDoc.set({
        'isArchived': true,
        'archivedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      debugPrint('[MonthlyReset] Archived period: $periodId');
    } catch (e) {
      debugPrint('[MonthlyReset] Error archiving period $periodId: $e');
    }
  }

  /// Create a period record for the current month
  Future<void> _createCurrentPeriod(
    String userId,
    String periodId,
    double monthlySalary,
    double budgetLimit,
  ) async {
    try {
      final period = MonthlyPeriodModel.forCurrentMonth(
        monthlySalary: monthlySalary,
        budgetLimit: budgetLimit,
      );

      await _firestore
          .collection('users')
          .doc(userId)
          .collection('periods')
          .doc(periodId)
          .set(period.toMap());

      debugPrint('[MonthlyReset] Created current period: $periodId');
    } catch (e) {
      debugPrint('[MonthlyReset] Error creating period: $e');
    }
  }

  /// Auto-credit the monthly salary as income
  Future<void> _creditMonthlySalary(String userId, double amount) async {
    try {
      final now = DateTime.now();
      final incomeRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('income')
          .doc();

      final income = IncomeModel(
        id: incomeRef.id,
        amount: amount,
        source: 'Monthly Salary (Auto-credited)',
        date: DateTime(now.year, now.month, 1), // First day of month
        type: 'salary',
      );

      await incomeRef.set(income.toMap());
      debugPrint('[MonthlyReset] Credited monthly salary: $amount');
    } catch (e) {
      debugPrint('[MonthlyReset] Error crediting salary: $e');
    }
  }

  /// Get all periods for a user (for historical view)
  Stream<List<MonthlyPeriodModel>> watchUserPeriods(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('periods')
        .orderBy('year', descending: true)
        .orderBy('month', descending: true)
        .limit(12) // Keep last 12 months
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => MonthlyPeriodModel.fromDoc(doc))
            .toList());
  }

  /// Get the current period
  Future<MonthlyPeriodModel?> getCurrentPeriod(String userId) async {
    try {
      final now = DateTime.now();
      final periodId = '${now.year}-${now.month.toString().padLeft(2, '0')}';
      
      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('periods')
          .doc(periodId)
          .get();

      if (doc.exists) {
        return MonthlyPeriodModel.fromDoc(doc);
      }
      return null;
    } catch (e) {
      debugPrint('[MonthlyReset] Error getting current period: $e');
      return null;
    }
  }

  /// Clean up old periods (older than 1 year)
  Future<void> cleanupOldPeriods(String userId) async {
    try {
      final oneYearAgo = DateTime.now().subtract(const Duration(days: 365));
      final cutoffPeriodId = '${oneYearAgo.year}-${oneYearAgo.month.toString().padLeft(2, '0')}';

      final oldPeriods = await _firestore
          .collection('users')
          .doc(userId)
          .collection('periods')
          .where('isArchived', isEqualTo: true)
          .get();

      final batch = _firestore.batch();
      for (final doc in oldPeriods.docs) {
        if (doc.id.compareTo(cutoffPeriodId) < 0) {
          batch.delete(doc.reference);
        }
      }

      await batch.commit();
      debugPrint('[MonthlyReset] Cleaned up old periods');
    } catch (e) {
      debugPrint('[MonthlyReset] Error cleaning up old periods: $e');
    }
  }
}
