import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/income_model.dart';

class IncomeService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final IncomeService instance = IncomeService._();
  IncomeService._();

  /// Add manual income (type: "other")
  Future<void> addIncome({
    required String userId,
    required double amount,
    required String source,
    required DateTime date,
  }) async {
    final doc = _firestore.collection('users').doc(userId).collection('income').doc();
    final income = IncomeModel(
      id: doc.id,
      amount: amount,
      source: source,
      date: date,
      type: 'other',
    );
    await doc.set(income.toMap());
  }

  /// Stream all income for a user
  Stream<List<IncomeModel>> incomeStream(String userId) {
    return _firestore
      .collection('users')
      .doc(userId)
      .collection('income')
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => IncomeModel.fromDoc(doc)).toList());
  }

  /// Get total income for a user
  Future<double> getTotalIncome(String userId) async {
    final snapshot = await _firestore.collection('users').doc(userId).collection('income').get();
    return snapshot.docs.fold<double>(0.0, (total, doc) {
      final data = doc.data();
      return total + ((data['amount'] as num?)?.toDouble() ?? 0.0);
    });
  }
}
