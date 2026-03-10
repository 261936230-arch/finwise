import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/transaction_model.dart';
// Storage removed: pure Firestore setup

/// Service for aggregating transaction totals per month.
class TransactionService {
  TransactionService._internal(this._firestore);

  static final TransactionService _instance = TransactionService._internal(FirebaseFirestore.instance);
  static TransactionService get instance => _instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _transactionsRef(String uid) =>
      _firestore.collection('users').doc(uid).collection('transactions');

  /// Compute total spent for the current month (expenses only).
  Future<double> getTotalSpentForMonth(String uid) async {
    try {
      final now = DateTime.now();
      final startOfMonth = DateTime(now.year, now.month, 1);
      final endOfMonth = DateTime(now.year, now.month + 1, 1).subtract(const Duration(milliseconds: 1));

      final query = _transactionsRef(uid)
          .where('type', isEqualTo: 'expense')
          .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfMonth))
          .where('date', isLessThanOrEqualTo: Timestamp.fromDate(endOfMonth));

      final snapshot = await query.get();
      if (snapshot.size == 0) return 0.0;
      double total = 0.0;
      for (final doc in snapshot.docs) {
        final data = doc.data();
        final amount = (data['amount'] as num?)?.toDouble() ?? 0.0;
        total += amount.abs();
      }
      return total;
    } catch (e) {
      debugPrint('getTotalSpentForMonth error: $e');
      return 0.0;
    }
  }

  /// Stream of total spent for the current month.
  Stream<double> spentStreamForMonth(String uid) {
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final endOfMonth = DateTime(now.year, now.month + 1, 1).subtract(const Duration(milliseconds: 1));

    final query = _transactionsRef(uid)
        .where('type', isEqualTo: 'expense')
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfMonth))
        .where('date', isLessThanOrEqualTo: Timestamp.fromDate(endOfMonth));

    // Single listener, aggregate in code.
    return query.snapshots().map((snapshot) {
      double total = 0.0;
      for (final doc in snapshot.docs) {
        final data = doc.data();
        final amount = (data['amount'] as num?)?.toDouble() ?? 0.0;
        total += amount.abs();
      }
      return total;
    }).handleError((error) {
      debugPrint('spentStreamForMonth error: $error');
    });
  }

  /// Total spent by a specific category in the current month.
  Future<double> getTotalSpentByCategory(String uid, String categoryId) async {
    try {
      final now = DateTime.now();
      final startOfMonth = DateTime(now.year, now.month, 1);
      final endOfMonth = DateTime(now.year, now.month + 1, 1).subtract(const Duration(milliseconds: 1));

      final query = _transactionsRef(uid)
          .where('type', isEqualTo: 'expense')
          .where('categoryId', isEqualTo: categoryId)
          .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfMonth))
          .where('date', isLessThanOrEqualTo: Timestamp.fromDate(endOfMonth));

      final snapshot = await query.get();
      if (snapshot.size == 0) return 0.0;
      double total = 0.0;
      for (final doc in snapshot.docs) {
        final amount = (doc.data()['amount'] as num?)?.toDouble() ?? 0.0;
        total += amount.abs();
      }
      return total;
    } catch (e) {
      debugPrint('getTotalSpentByCategory error: $e');
      return 0.0;
    }
  }

  /// Real-time map of categoryId -> spent total for current month.
  Stream<Map<String, double>> categorySpentStream(String uid) {
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final endOfMonth = DateTime(now.year, now.month + 1, 1).subtract(const Duration(milliseconds: 1));

    final query = _transactionsRef(uid)
        .where('type', isEqualTo: 'expense')
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfMonth))
        .where('date', isLessThanOrEqualTo: Timestamp.fromDate(endOfMonth));

    return query.snapshots().map((snapshot) {
      final Map<String, double> totals = {};
      for (final doc in snapshot.docs) {
        final data = doc.data();
        final amount = (data['amount'] as num?)?.toDouble() ?? 0.0;
        final categoryId = (data['categoryId'] as String?) ?? 'misc';
        totals[categoryId] = (totals[categoryId] ?? 0.0) + amount.abs();
      }
      return totals;
    }).handleError((error) {
      debugPrint('categorySpentStream error: $error');
    });
  }

  /// Real-time 7-day spending totals [index 0 => 6 days ago, index 6 => today].
  Stream<List<double>> last7DaysSpentStream(String uid) {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 6));
    final end = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);

    final query = _transactionsRef(uid)
        .where('type', isEqualTo: 'expense')
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('date', isLessThanOrEqualTo: Timestamp.fromDate(end));

    return query.snapshots().map((snapshot) {
      final Map<int, double> dayToValue = {for (var i = 0; i < 7; i++) i: 0.0};
      for (final doc in snapshot.docs) {
        final data = doc.data();
        final ts = data['date'];
        DateTime dt;
        if (ts is Timestamp) {
          dt = ts.toDate();
        } else if (ts is int) {
          dt = DateTime.fromMillisecondsSinceEpoch(ts);
        } else {
          continue;
        }
        if (dt.isBefore(start) || dt.isAfter(end)) continue;
        final diffDays = dt.difference(start).inDays; // 0..6
        if (diffDays >= 0 && diffDays < 7) {
          final amount = (data['amount'] as num?)?.toDouble() ?? 0.0;
          dayToValue[diffDays] = (dayToValue[diffDays] ?? 0.0) + amount.abs();
        }
      }
      return List<double>.generate(7, (i) => dayToValue[i] ?? 0.0);
    }).handleError((error) {
      debugPrint('last7DaysSpentStream error: $error');
    });
  }

  /// Add a transaction document (Firestore only).
  Future<void> addTransaction(String uid, TransactionModel txn) async {
    try {
      final col = _transactionsRef(uid);
      final id = txn.id.isNotEmpty ? txn.id : col.doc().id;
      await col.doc(id).set(txn.copyWith(id: id).toJson());
    } catch (e) {
      debugPrint('addTransaction error: $e');
    }
  }

  /// Update a transaction document by id (Firestore only).
  Future<void> updateTransaction(String uid, TransactionModel txn) async {
    try {
      if (txn.id.isEmpty) throw ArgumentError('txn.id is required for update');
      await _transactionsRef(uid).doc(txn.id).update(txn.toJson());
    } catch (e) {
      debugPrint('updateTransaction error: $e');
    }
  }

  /// Delete a transaction document (Firestore only).
  Future<void> deleteTransaction(String uid, String txnId) async {
    try {
      await _transactionsRef(uid).doc(txnId).delete();
    } catch (e) {
      debugPrint('deleteTransaction error: $e');
    }
  }

  /// Alias for monthly spent stream for clarity in UI/data layers.
  /// Reuses `spentStreamForMonth` to emit real-time total spent for the month.
  Stream<double> monthlySpentStream(String uid) => spentStreamForMonth(uid);
}
