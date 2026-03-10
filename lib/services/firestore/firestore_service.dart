import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/budget_model.dart';
import '../../models/expense_model.dart';
import '../../models/goal_model.dart';
import '../../models/income_model.dart';
import '../../models/asset_model.dart';

class FirestoreService {
  FirestoreService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance {
    _firestore.settings = const Settings(persistenceEnabled: true);
  }

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _userCollection(String uid) =>
      _firestore.collection('users').doc(uid).collection('profile');

  DocumentReference<Map<String, dynamic>> _profileDoc(String uid) =>
      _userCollection(uid).doc('data');

  CollectionReference<Map<String, dynamic>> _expenses(String uid) =>
      _firestore.collection('users').doc(uid).collection('expenses');

  CollectionReference<Map<String, dynamic>> _income(String uid) =>
      _firestore.collection('users').doc(uid).collection('income');

  CollectionReference<Map<String, dynamic>> _goals(String uid) =>
      _firestore.collection('users').doc(uid).collection('goals');

    CollectionReference<Map<String, dynamic>> _assets(String uid) =>
      _firestore.collection('users').doc(uid).collection('assets');

  // Expenses
  Future<ExpenseModel> addExpense(String userId, ExpenseModel expense) async {
    final collection = _expenses(userId);
    final doc = expense.id.isEmpty ? collection.doc() : collection.doc(expense.id);
    final data = expense.copyWith(id: doc.id);
    await doc.set(data.toMap());
    return data;
  }

  Stream<List<ExpenseModel>> watchExpenses(String userId) {
    return _expenses(userId)
        .orderBy('date', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(ExpenseModel.fromDoc).toList());
  }

  Future<List<ExpenseModel>> getExpenses(String userId) async {
    final snap = await _expenses(userId).orderBy('date', descending: true).get();
    return snap.docs.map(ExpenseModel.fromDoc).toList();
  }

  Future<void> deleteExpense(String userId, String expenseId) {
    return _expenses(userId).doc(expenseId).delete();
  }

  Future<void> updateExpense(String userId, ExpenseModel expense) {
    return _expenses(userId).doc(expense.id).update(expense.toMap());
  }

  // Income
  Future<IncomeModel> addIncome(String userId, IncomeModel income) async {
    final collection = _income(userId);
    final doc = income.id.isEmpty ? collection.doc() : collection.doc(income.id);
    final data = income.copyWith(id: doc.id);
    await doc.set(data.toMap());
    return data;
  }

  Stream<List<IncomeModel>> watchIncome(String userId) {
    return _income(userId)
        .orderBy('date', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(IncomeModel.fromDoc).toList());
  }

  Future<List<IncomeModel>> getIncome(String userId) async {
    final snap = await _income(userId).orderBy('date', descending: true).get();
    return snap.docs.map(IncomeModel.fromDoc).toList();
  }

  // Budget
  Future<void> setBudgetLimit(String userId, double limit) {
    return _profileDoc(userId).set(
      {
        'budgetLimit': limit,
        'budgetUpdatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Future<BudgetModel> getBudgetLimit(String userId) async {
    final doc = await _profileDoc(userId).get();
    return BudgetModel.fromMap(doc.data());
  }

  // Goals
  Future<GoalModel> addGoal(String userId, GoalModel goal) async {
    final collection = _goals(userId);
    final doc = goal.id.isEmpty ? collection.doc() : collection.doc(goal.id);
    final data = goal.copyWith(id: doc.id);
    await doc.set(data.toMap());
    return data;
  }

  Stream<List<GoalModel>> getGoals(String userId) {
    return _goals(userId)
        .orderBy('targetAmount', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(GoalModel.fromDoc).toList());
  }

  // Assets
  Future<AssetModel> addAsset(String userId, AssetModel asset) async {
    final collection = _assets(userId);
    final doc = asset.id.isEmpty ? collection.doc() : collection.doc(asset.id);
    final data = asset.copyWith(id: doc.id);
    await doc.set(data.toMap());
    return data;
  }

  Future<void> updateAsset(String userId, AssetModel asset) async {
    await _assets(userId).doc(asset.id).update(asset.toMap());
  }

  Future<void> deleteAsset(String userId, String assetId) async {
    await _assets(userId).doc(assetId).delete();
  }

  Stream<List<AssetModel>> watchAssets(String userId) {
    return _assets(userId)
        .orderBy('dateAdded', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(AssetModel.fromDoc).toList());
  }

  Future<List<AssetModel>> getAssets(String userId) async {
    final snap = await _assets(userId).orderBy('dateAdded', descending: true).get();
    return snap.docs.map(AssetModel.fromDoc).toList();
  }
}
