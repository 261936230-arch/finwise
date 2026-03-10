import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/category_model.dart';
// Storage removed: pure Firestore setup

/// Service to manage categories under `users/{uid}/categories`.
class CategoryService {
  CategoryService._internal(this._firestore);
  static final CategoryService _instance = CategoryService._internal(FirebaseFirestore.instance);
  static CategoryService get instance => _instance;

  final FirebaseFirestore _firestore;

  CollectionReference<CategoryModel> _categoriesRef(String uid) => _firestore
      .collection('users')
      .doc(uid)
      .collection('categories')
      .withConverter<CategoryModel>(
        fromFirestore: (snap, _) => CategoryModel.fromJson(snap.data() ?? {}, id: snap.id),
        toFirestore: (category, _) => category.toJson(),
      );

  /// Create default categories if none exist.
  Future<void> createDefaultCategories(String uid) async {
    final ref = _categoriesRef(uid);
    final existing = await ref.limit(1).get();
    if (existing.size > 0) return; // already present
    final batch = _firestore.batch();
    for (final cat in CategoryModel.defaultCategories) {
      batch.set(ref.doc(cat.id), cat);
    }
    await batch.commit();
  }

  Stream<List<CategoryModel>> categoriesStream(String uid) {
    return _categoriesRef(uid).snapshots().map((qs) => qs.docs.map((d) => d.data()).toList());
  }

  Future<void> addCategory(String uid, CategoryModel category) async {
    await _categoriesRef(uid).doc(category.id).set(category);
  }

  Future<void> deleteCategory(String uid, String categoryId) async {
    await _categoriesRef(uid).doc(categoryId).delete();
  }

  Future<void> updateCategory(String uid, CategoryModel category) async {
    await _categoriesRef(uid).doc(category.id).update(category.toJson());
  }

  // Export removed: Firestore-only
}
