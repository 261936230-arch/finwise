import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
// Storage removed: pure Firestore setup

import '../models/user_model.dart';

/// Custom exception thrown when a user document doesn't exist.
class UserNotFoundException implements Exception {
  final String message;
  UserNotFoundException([this.message = 'User not found']);
  @override
  String toString() => 'UserNotFoundException: $message';
}

/// Custom exception thrown when input validation fails.
class InvalidInputException implements Exception {
  final String message;
  InvalidInputException(this.message);
  @override
  String toString() => 'InvalidInputException: $message';
}

/// Custom exception thrown when Firestore operations fail.
class FirestoreOperationException implements Exception {
  final String message;
  final Object? cause;
  FirestoreOperationException(this.message, {this.cause});
  @override
  String toString() => 'FirestoreOperationException: $message${cause != null ? ' (cause: $cause)' : ''}';
}

/// Service responsible for CRUD operations on `users/{uid}` in Firestore.
///
/// - Ensures one document per user (createIfMissing).
/// - Provides fetching and a live stream with caching.
/// - Updates individual fields safely via `.update()`.
/// - Writes `createdAt` using `Timestamp.now()` on creation and preserves it on updates.
class UserService {
  UserService._internal(FirebaseFirestore firestore)
      : _firestore = firestore,
        usersRef = firestore.collection('users').withConverter<UserModel>(
              fromFirestore: (snap, _) {
                if (!snap.exists) return null as UserModel; // will be handled by caller
                final data = snap.data() as Map<String, dynamic>;
                // Ensure uid is set from doc id if missing
                data['uid'] ??= snap.id;
                return UserModel.fromJson(data);
              },
              toFirestore: (user, _) => user.toJson(),
            );

  static final UserService _instance = UserService._internal(FirebaseFirestore.instance);
  factory UserService() => _instance;
  static UserService get instance => _instance;

  final FirebaseFirestore _firestore;
  final CollectionReference<UserModel> usersRef;

  /// Simple in-memory cache for the last fetched user per UID.
  final Map<String, UserModel?> _cache = {};

  /// Stream controllers per UID to avoid duplicate listeners.
  final Map<String, Stream<UserModel?>> _streams = {};

  /// Fetch a user profile by UID. Returns null if it doesn't exist.
  Future<UserModel?> getUser(String uid) async {
    try {
      // Return cached instance if available to avoid duplicate reads.
      if (_cache.containsKey(uid)) {
        return _cache[uid];
      }

      final doc = await usersRef.doc(uid).get();
      if (!doc.exists) {
        _cache[uid] = null;
        return null;
      }

      final data = doc.data();
      _cache[uid] = data;
      return data;
    } catch (e) {
      throw FirestoreOperationException('Failed to fetch user', cause: e);
    }
  }

  /// Stream changes to the user profile. Emits null if the document is deleted.
  Stream<UserModel?> userStream(String uid) {
    // Reuse existing stream to avoid duplicate listeners.
    if (_streams.containsKey(uid)) {
      return _streams[uid]!;
    }

    final stream = usersRef.doc(uid).snapshots().map((snapshot) {
      if (!snapshot.exists) {
        _cache[uid] = null;
        return null;
      }
      final data = snapshot.data();
      _cache[uid] = data;
      return data;
    }).handleError((error) {
      // Surface but also keep app stable.
      debugPrint('userStream error for $uid: $error');
    }).asBroadcastStream();

    _streams[uid] = stream;
    return stream;
  }

  /// Create a profile document if missing. Does nothing if it already exists.
  Future<void> createUserIfMissing(String uid) async {
    try {
      final doc = await usersRef.doc(uid).get();
      if (doc.exists) return;

      final model = UserModel(
        uid: uid,
        displayName: '',
        currency: 'USD',
        monthlyBudget: 0.0,
        photoUrl: null,
        createdAt: DateTime.now(),
      );

      await usersRef.doc(uid).set(model);
      _cache[uid] = model;
    } catch (e) {
      throw FirestoreOperationException('Failed to create user profile', cause: e);
    }
  }

  /// Update only the `name` field.
  Future<void> updateName(String uid, String name) async {
    if (name.trim().isEmpty) {
      throw InvalidInputException('Name cannot be empty');
    }
    await _safeFieldUpdate(uid, {'name': name.trim()});
  }

  /// Update only the `currency` field.
  Future<void> updateCurrency(String uid, String currency) async {
    if (currency.trim().isEmpty || currency.trim().length > 10) {
      throw InvalidInputException('Currency must be a short non-empty code');
    }
    await _safeFieldUpdate(uid, {'currency': currency.trim().toUpperCase()});
  }

  /// Update only the `monthlyBudget` field.
  Future<void> updateBudget(String uid, double monthlyBudget) async {
    if (monthlyBudget.isNaN || monthlyBudget.isInfinite || monthlyBudget < 0) {
      throw InvalidInputException('Monthly budget must be a non-negative number');
    }
    debugPrint('[UserService] Updating budget for $uid to $monthlyBudget');
    await _safeFieldUpdate(uid, {'monthlyBudget': monthlyBudget});
    debugPrint('[UserService] Budget update complete');
  }

  /// Update only the `avatarUrl` field.
  Future<void> updateAvatarUrl(String uid, String url) async {
    if (url.trim().isEmpty) {
      throw InvalidInputException('Avatar URL cannot be empty');
    }
    await _safeFieldUpdate(uid, {'photoUrl': url.trim()});
  }

  /// Update only the `monthlySalary` field.
  Future<void> updateMonthlySalary(String uid, double monthlySalary) async {
    if (monthlySalary.isNaN || monthlySalary.isInfinite || monthlySalary < 0) {
      throw InvalidInputException('Monthly salary must be a non-negative number');
    }
    await _safeFieldUpdate(uid, {'monthlySalary': monthlySalary});
  }

  /// Update only the `lastResetMonth` field.
  Future<void> updateLastResetMonth(String uid, String lastResetMonth) async {
    await _safeFieldUpdate(uid, {'lastResetMonth': lastResetMonth});
  }

  /// Compute budget used percentage using the model's helper.
  /// Returns `null` if user does not exist.
  Future<double?> budgetUsedPercentage(String uid, {required double used}) async {
    final user = await getUser(uid);
    if (user == null) return null;
    return user.budgetUsedPercentage(used);
  }

  /// Convenience helper to get budget stats for dashboard.
  ///
  /// Note: `used` is expected to be computed from transaction totals externally
  /// and passed in here.
  Future<Map<String, dynamic>?> getBudgetStats(String uid, {required double used}) async {
    final user = await getUser(uid);
    if (user == null) return null;
    final limit = user.monthlyBudget ?? 0.0;
    final left = (limit - used).clamp(0.0, double.infinity);
    final percentage = user.budgetUsedPercentage(used);
    return {
      'limit': limit,
      'used': used,
      'left': left,
      'percentage': percentage,
    };
  }

  /// Internal helper to perform a safe single-field update using `.update()`.
  Future<void> _safeFieldUpdate(String uid, Map<String, Object?> update) async {
    try {
      // Ensure the document exists; avoid accidentally creating via update.
      final doc = await usersRef.doc(uid).get();
      if (!doc.exists) {
        throw UserNotFoundException('Cannot update; user "$uid" does not exist');
      }
      await usersRef.doc(uid).update(update);

      // Update cache proactively.
      final current = _cache[uid] ?? doc.data();
      if (current != null) {
        final updated = current.copyWith(
          displayName: update.containsKey('name') ? update['name'] as String? : null,
          currency: update.containsKey('currency') ? update['currency'] as String? : null,
          monthlyBudget: update.containsKey('monthlyBudget') ? update['monthlyBudget'] as double? : null,
          photoUrl: update.containsKey('photoUrl') ? update['photoUrl'] as String? : null,
          monthlySalary: update.containsKey('monthlySalary') ? update['monthlySalary'] as double? : null,
          lastResetMonth: update.containsKey('lastResetMonth') ? update['lastResetMonth'] as String? : null,
          // createdAt intentionally not updated/preserved
        );
        _cache[uid] = updated;
      } else {
        // Fallback: refetch to refresh cache.
        final fresh = (await usersRef.doc(uid).get()).data();
        _cache[uid] = fresh;
      }
    } catch (e) {
      throw FirestoreOperationException('Failed to update user field', cause: e);
    }
  }

  /// Helper to load the currently signed-in user's profile.
  ///
  /// Grabs `FirebaseAuth.instance.currentUser?.uid`, fetches the user via
  /// `getUser(uid)`, caches internally, and returns the model.
  Future<UserModel?> loadCurrentUser() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null || uid.isEmpty) return null;
      final user = await getUser(uid);
      _cache[uid] = user;
      return user;
    } catch (e) {
      debugPrint('loadCurrentUser failed: $e');
      return null;
    }
  }
}

// Summary:
// File: lib/services/user_service.dart
// Handles: Firestore CRUD for users/{uid}, caching, streaming, and safe single-field updates.
// Usage: Will be used in auth flow to ensure profile existence, dashboard budget stats, profile screen and settings for editing user info.
