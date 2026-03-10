/// User profile model for Finwise.
///
/// This class represents a data-only user profile that is persisted in
/// Firestore (excluding any image bytes). It provides:
/// - A const constructor
/// - JSON serialization/deserialization that is safe with Firestore types
///   (e.g., `Timestamp`) and missing keys
/// - Value equality via overridden `==` and `hashCode`
/// - A `copyWith` method for immutable updates
/// - Utility helpers for validity and budget usage percentage
///
/// Firestore note:
/// - When reading from Firestore, `createdAt` may be a `Timestamp`, an `int`
///   (millisecondsSinceEpoch), or missing entirely.
/// - When writing to Firestore, this model encodes `createdAt` as
///   `millisecondsSinceEpoch`. If you prefer using Firestore `Timestamp`,
///   replace the `int` with `Timestamp.fromMillisecondsSinceEpoch(...)` in
///   `toJson()`.
library;

import 'package:flutter/foundation.dart';

/// Optionally import Firestore Timestamp if you want tighter type checks.
/// We avoid a hard dependency in serialization to keep the model portable.
/// Uncomment if you plan to use Timestamp directly in toJson:
/// import 'package:cloud_firestore/cloud_firestore.dart';

@immutable
class UserModel {
  /// The Firebase Auth UID uniquely identifying the user.
  final String uid;

  /// Optional display name shown in the UI.
  final String? displayName;

  /// Optional email address associated with the account.
  final String? email;

  /// Optional phone number.
  final String? phone;

  /// Optional monthly budget (e.g., in PKR), used for analytics/budgets.
  final double? monthlyBudget;

  /// Optional monthly salary to be auto-credited at the start of each month.
  final double? monthlySalary;

  /// Optional preferred currency code (e.g., 'PKR').
  final String? currency;

  /// Optional profile photo URL (data-only reference; image not stored in app).
  final String? photoUrl;

  /// Optional account creation time.
  final DateTime? createdAt;

  /// Last month when reset was performed (format: "YYYY-MM")
  final String? lastResetMonth;

  /// Creates an immutable [UserModel].
  const UserModel({
    required this.uid,
    this.displayName,
    this.email,
    this.phone,
    this.monthlyBudget,
    this.monthlySalary,
    this.currency,
    this.photoUrl,
    this.createdAt,
    this.lastResetMonth,
  });

  /// Deserializes a [UserModel] from a JSON map.
  ///
  /// Safely converts Firestore/JSON types:
  /// - `createdAt` may be: `Timestamp`, `int` (ms since epoch), ISO `String`, or missing.
  /// - Missing keys are handled and result in `null` for optional fields.
  static UserModel fromJson(Map<String, dynamic> json) {
    // uid is required; fall back to empty string if absent.
    final String uid = (json['uid'] ?? '') as String;

    // Handle createdAt in various possible forms.
    DateTime? createdAt;
    final dynamic rawCreatedAt = json['createdAt'];
    if (rawCreatedAt != null) {
      if (rawCreatedAt is int) {
        // Milliseconds since epoch
        createdAt = DateTime.fromMillisecondsSinceEpoch(rawCreatedAt, isUtc: false);
      } else if (rawCreatedAt is String) {
        // Try to parse ISO-8601 string
        try {
          createdAt = DateTime.parse(rawCreatedAt);
        } catch (_) {
          createdAt = null;
        }
      } else {
        // Try to support Firestore Timestamp without importing its type directly.
        // If you import Timestamp from cloud_firestore, you can do:
        // if (rawCreatedAt is Timestamp) createdAt = rawCreatedAt.toDate();
        final String typeName = rawCreatedAt.runtimeType.toString();
        if (typeName == 'Timestamp') {
          // Fallback approach: attempt `toDate()` via dynamic if present
          try {
            // ignore: avoid_dynamic_calls
            createdAt = (rawCreatedAt.toDate() as DateTime?);
          } catch (_) {
            createdAt = null;
          }
        } else {
          createdAt = null;
        }
      }
    }

    return UserModel(
      uid: uid,
      displayName: json['displayName'] as String?,
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      monthlyBudget: (json['monthlyBudget'] is num)
          ? (json['monthlyBudget'] as num).toDouble()
          : null,
      monthlySalary: (json['monthlySalary'] is num)
          ? (json['monthlySalary'] as num).toDouble()
          : null,
      currency: json['currency'] as String?,
      photoUrl: json['photoUrl'] as String?,
      createdAt: createdAt,
      lastResetMonth: json['lastResetMonth'] as String?,
    );
  }

  /// Serializes this [UserModel] into a JSON map.
  ///
  /// `createdAt` is encoded as `millisecondsSinceEpoch` to remain portable.
  /// If you prefer Firestore `Timestamp`, you may replace the `int` with:
  /// `Timestamp.fromMillisecondsSinceEpoch(createdAt.millisecondsSinceEpoch)`.
  Map<String, dynamic> toJson() => {
        'uid': uid,
        'displayName': displayName,
        'email': email,
        'phone': phone,
        'monthlyBudget': monthlyBudget,
        'monthlySalary': monthlySalary,
        'currency': currency,
        'photoUrl': photoUrl,
        'createdAt': createdAt?.millisecondsSinceEpoch,
        'lastResetMonth': lastResetMonth,
      };

  /// Returns a new [UserModel] copying current values and overriding with
  /// any provided non-null arguments.
  UserModel copyWith({
    String? uid,
    String? displayName,
    String? email,
    String? phone,
    double? monthlyBudget,
    double? monthlySalary,
    String? currency,
    String? photoUrl,
    DateTime? createdAt,
    String? lastResetMonth,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      monthlyBudget: monthlyBudget ?? this.monthlyBudget,
      monthlySalary: monthlySalary ?? this.monthlySalary,
      currency: currency ?? this.currency,
      photoUrl: photoUrl ?? this.photoUrl,
      createdAt: createdAt ?? this.createdAt,
      lastResetMonth: lastResetMonth ?? this.lastResetMonth,
    );
  }

  /// True if the model has a non-empty UID.
  bool isValid() => uid.trim().isNotEmpty;

  /// Calculates used budget percentage (0..100) safely.
  ///
  /// If `monthlyBudget` is null or <= 0, returns 0.0.
  /// Otherwise returns `used / monthlyBudget * 100`, clamped to [0, 100].
  double budgetUsedPercentage(double used) {
    final double? total = monthlyBudget;
    if (total == null || total <= 0) return 0.0;
    final pct = (used / total) * 100.0;
    if (pct.isNaN) return 0.0;
    return pct.clamp(0.0, 100.0);
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserModel &&
        other.uid == uid &&
        other.displayName == displayName &&
        other.email == email &&
        other.phone == phone &&
        other.monthlyBudget == monthlyBudget &&
        other.monthlySalary == monthlySalary &&
        other.currency == currency &&
        other.photoUrl == photoUrl &&
        other.lastResetMonth == lastResetMonth &&
        _dateEquals(other.createdAt, createdAt);
  }

  @override
  int get hashCode => Object.hash(
        uid,
        displayName,
        email,
        phone,
        monthlyBudget,
        monthlySalary,
        currency,
        photoUrl,
        lastResetMonth,
        createdAt?.millisecondsSinceEpoch,
      );

  static bool _dateEquals(DateTime? a, DateTime? b) {
    if (a == null && b == null) return true;
    if (a == null || b == null) return false;
    return a.millisecondsSinceEpoch == b.millisecondsSinceEpoch;
  }
}
