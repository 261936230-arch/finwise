import 'dart:convert';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

/// StorageService persists app data (numeric/text only) as JSON files
/// in Firebase Storage. No images or binary media are stored.
class StorageService {
  StorageService._internal(this._storage);
  static final StorageService _instance = StorageService._internal(FirebaseStorage.instance);
  static StorageService get instance => _instance;

  final FirebaseStorage _storage;

  /// Upload a JSON serializable map to the given storage path.
  /// Data is encoded as UTF-8 JSON and written using putString with metadata.
  Future<void> uploadJsonData(String path, Map<String, dynamic> data) async {
    try {
      final ref = _storage.ref(path);
      final jsonStr = jsonEncode(data);
      await ref.putString(
        jsonStr,
        metadata: SettableMetadata(contentType: 'application/json; charset=utf-8'),
      );
    } catch (e) {
      debugPrint('StorageService.uploadJsonData error ($path): $e');
    }
  }

  /// Retrieve JSON data from storage and decode to a Map.
  /// Returns null if the object is missing or on error.
  Future<Map<String, dynamic>?> getJsonData(String path) async {
    try {
      final ref = _storage.ref(path);
      final data = await ref.getData(5 * 1024 * 1024); // up to 5MB
      if (data == null) return null;
      final str = utf8.decode(data);
      final decoded = jsonDecode(str);
      if (decoded is Map<String, dynamic>) return decoded;
      return null;
    } on FirebaseException catch (e) {
      if (e.code == 'object-not-found') return null;
      debugPrint('StorageService.getJsonData error ($path): $e');
      return null;
    } catch (e) {
      debugPrint('StorageService.getJsonData error ($path): $e');
      return null;
    }
  }

  /// Delete a storage object if it exists.
  Future<void> deleteData(String path) async {
    try {
      final ref = _storage.ref(path);
      await ref.delete();
    } on FirebaseException catch (e) {
      if (e.code == 'object-not-found') return; // safe to ignore
      debugPrint('StorageService.deleteData error ($path): $e');
    } catch (e) {
      debugPrint('StorageService.deleteData error ($path): $e');
    }
  }
}
