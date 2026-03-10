import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart';

class AuthService {
  AuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<UserCredential> signUpWithEmail({
    required String email,
    required String password,
    String? name,
    String? photoUrl,
    String? theme,
    String? language,
    Map<String, dynamic>? extraProfileData,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(email: email, password: password);
    // Associate analytics user id
    await FirebaseAnalytics.instance.setUserId(id: credential.user!.uid);
    try {
      await _upsertProfile(
        credential.user!,
        name: name,
        photoUrl: photoUrl,
        theme: theme,
        language: language,
        extraProfileData: extraProfileData,
      );
    } catch (e) {
      debugPrint('Profile upsert failed (signup): $e');
    }
    return credential;
  }

  Future<UserCredential> signInWithEmail({required String email, required String password}) async {
    final credential = await _auth.signInWithEmailAndPassword(email: email, password: password);
    await FirebaseAnalytics.instance.setUserId(id: credential.user!.uid);
    return credential;
  }

  Future<void> signOut() async {
    debugPrint('[AuthService] Sign out requested (full Google + Firebase)');
    final g = GoogleSignIn();
    // 1. Firebase sign-out first so auth stream emits null quickly.
    try {
      await _auth.signOut();
      debugPrint('[AuthService] FirebaseAuth.signOut complete');
    } catch (e) {
      debugPrint('[AuthService] Firebase signOut error: $e');
    }
    // 2. Explicit Google sign-out (even if isSignedIn reports false on some OEMs)
    try {
      await g.signOut();
      debugPrint('[AuthService] GoogleSignIn.signOut complete');
    } catch (e) {
      debugPrint('[AuthService] Google signOut error: $e');
    }
    // 3. Disconnect to revoke and clear stale cached session (fixes Xiaomi stale token DEVELOPER_ERROR)
    try {
      await g.disconnect();
      debugPrint('[AuthService] GoogleSignIn.disconnect complete');
    } catch (e) {
      debugPrint('[AuthService] Google disconnect error: $e');
    }
    debugPrint('[AuthService] Post signOut currentUser=${_auth.currentUser}');
  }

  // Force clearing any residual Google session (use sparingly / debug only)
  Future<void> forceGoogleSessionReset() async {
    debugPrint('[AuthService] forceGoogleSessionReset START');
    final g = GoogleSignIn();
    try { await g.signOut(); debugPrint('[AuthService] force signOut done'); } catch (e) { debugPrint('[AuthService] force signOut error: $e'); }
    try { await g.disconnect(); debugPrint('[AuthService] force disconnect done'); } catch (e) { debugPrint('[AuthService] force disconnect error: $e'); }
    debugPrint('[AuthService] forceGoogleSessionReset END');
  }

  Future<UserCredential> signInWithGoogle() async {
    debugPrint('[AuthService] Google sign-in START');
    final g = GoogleSignIn();
    // Always interactive to avoid stale silent state issues.
    GoogleSignInAccount? googleUser = await g.signIn();
    if (googleUser == null) {
      debugPrint('[AuthService] User canceled interactive Google sign-in');
      throw FirebaseAuthException(code: 'sign_in_canceled', message: 'Canceled');
    }
    debugPrint('[AuthService] Google account picked: ${googleUser.email}');

    final googleAuth = await googleUser.authentication;
    if (googleAuth.idToken == null) {
      debugPrint('[AuthService] Missing idToken');
      throw FirebaseAuthException(code: 'missing_id_token', message: 'Missing id token');
    }
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );
    debugPrint('[AuthService] Firebase credential ready');
    UserCredential userCredential;
    try {
      userCredential = await _auth.signInWithCredential(credential).timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          debugPrint('[AuthService] signInWithCredential timeout');
          throw FirebaseAuthException(code: 'timeout', message: 'Google sign-in timed out');
        },
      );
    } on FirebaseAuthException catch (e) {
      debugPrint('[AuthService] FirebaseAuthException: ${e.code} ${e.message}');
      rethrow;
    } catch (e) {
      debugPrint('[AuthService] Unexpected signInWithCredential error: $e');
      rethrow;
    }
    debugPrint('[AuthService] Firebase sign-in success uid=${userCredential.user?.uid}');

    try {
      await FirebaseAnalytics.instance.setUserId(id: userCredential.user!.uid);
    } catch (e) {
      debugPrint('[AuthService] Analytics setUserId failed: $e');
    }

    try {
      await _upsertProfile(
        userCredential.user!,
        name: googleUser.displayName,
        photoUrl: googleUser.photoUrl,
        language: 'en',
      );
      debugPrint('[AuthService] Profile upserted');
    } catch (e) {
      debugPrint('[AuthService] Profile upsert failed: $e');
    }
    return userCredential;
  }

  Future<void> sendPasswordReset(String email) {
    return _auth.sendPasswordResetEmail(email: email);
  }

  Future<void> _upsertProfile(
    User user, {
    String? name,
    String? photoUrl,
    String? theme,
    String? language,
    double? budgetLimit,
    Map<String, dynamic>? extraProfileData,
  }) async {
    final profileRef = _firestore.collection('users').doc(user.uid).collection('profile').doc('data');
    await profileRef.set(
      {
        'name': name ?? user.displayName ?? 'FinWise user',
        'email': user.email,
        'photoUrl': photoUrl ?? user.photoURL,
        'theme': theme ?? 'dark',
        'language': language ?? 'en',
        'budgetLimit': budgetLimit ?? 0,
        'updatedAt': FieldValue.serverTimestamp(),
        if (extraProfileData != null) ...extraProfileData,
      },
      SetOptions(merge: true),
    );
  }
}
