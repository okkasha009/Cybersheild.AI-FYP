import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

class GoogleSignInResult {
  const GoogleSignInResult({
    required this.user,
    required this.isNewFirebaseUser,
    required this.needsProfileForm,
  });

  final User user;
  final bool isNewFirebaseUser;
  final bool needsProfileForm;
}

class AuthServiceException implements Exception {
  const AuthServiceException({
    required this.message,
    this.isCancellation = false,
  });

  final String message;
  final bool isCancellation;

  @override
  String toString() => 'AuthServiceException(message: $message)';
}

class AuthService {
  static Future<void>? _defaultGoogleSignInInitialization;

  AuthService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    GoogleSignIn? googleSignIn,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance,
       _googleSignIn = googleSignIn ?? GoogleSignIn.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final GoogleSignIn _googleSignIn;
  Future<void>? _googleSignInInitialization;

  Future<void> _ensureGoogleSignInInitialized() {
    if (identical(_googleSignIn, GoogleSignIn.instance)) {
      return _defaultGoogleSignInInitialization ??=
          _googleSignIn.initialize();
    }
    return _googleSignInInitialization ??= _googleSignIn.initialize();
  }

  Future<GoogleSignInResult> signInWithGoogle() async {
    try {
      final UserCredential credential;

      if (kIsWeb) {
        final provider = GoogleAuthProvider();
        credential = await _auth.signInWithPopup(provider);
      } else {
        await _ensureGoogleSignInInitialized();

        final GoogleSignInAccount googleUser;
        try {
          googleUser = await _googleSignIn.authenticate();
        } on GoogleSignInException catch (e) {
          if (e.code == GoogleSignInExceptionCode.canceled ||
              e.code == GoogleSignInExceptionCode.interrupted) {
            throw const AuthServiceException(
              message: 'Google sign in was cancelled.',
              isCancellation: true,
            );
          }

          throw AuthServiceException(
            message:
                e.description ?? 'Google sign in failed. Please try again.',
          );
        }

        final googleAuth = googleUser.authentication;
        if (googleAuth.idToken == null || googleAuth.idToken!.isEmpty) {
          throw const AuthServiceException(
            message: 'Google sign in failed. Missing ID token.',
          );
        }

        final oauthCredential = GoogleAuthProvider.credential(
          idToken: googleAuth.idToken,
        );

        credential = await _auth.signInWithCredential(oauthCredential);
      }

      final user = credential.user;
      if (user == null) {
        throw const AuthServiceException(
          message: 'Google sign in failed. Please try again.',
        );
      }

      final email = user.email?.trim() ?? '';
      if (email.isEmpty) {
        await _auth.signOut();
        throw const AuthServiceException(
          message: 'Selected Google account does not have an email address.',
        );
      }

      try {
        await createOrUpdateGoogleUserDocument(user: user);
      } on FirebaseException catch (_) {
        await _auth.signOut();
        rethrow;
      }

      final needsProfileForm = await shouldGoToProfileForm(user.uid);

      return GoogleSignInResult(
        user: user,
        isNewFirebaseUser: credential.additionalUserInfo?.isNewUser ?? false,
        needsProfileForm: needsProfileForm,
      );
    } on AuthServiceException {
      rethrow;
    } on FirebaseAuthException catch (e) {
      throw AuthServiceException(message: _firebaseAuthErrorMessage(e));
    } on FirebaseException catch (e) {
      throw AuthServiceException(
        message: e.message ?? 'Could not update your account in Firestore.',
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Google sign in failed: $e');
      }
      throw const AuthServiceException(
        message: 'Google sign in failed. Please try again.',
      );
    }
  }

  Future<void> createOrUpdateGoogleUserDocument({
    required User user,
  }) async {
    final docRef = _firestore.collection('users').doc(user.uid);
    final snapshot = await docRef.get();

    final displayName = (user.displayName ?? '').trim();
    final email = (user.email ?? '').trim();
    final photoUrl = (user.photoURL ?? '').trim();
    final now = FieldValue.serverTimestamp();

    if (!snapshot.exists) {
      await docRef.set({
        'uid': user.uid,
        'fullName': displayName,
        'email': email,
        if (photoUrl.isNotEmpty) 'photoUrl': photoUrl,
        'provider': 'google',
        'createdAt': now,
        'updatedAt': now,
      });
      return;
    }

    final existing = snapshot.data() ?? <String, dynamic>{};
    final updates = <String, dynamic>{
      'updatedAt': now,
    };

    final existingName = (existing['fullName'] ?? '').toString().trim();
    final existingEmail = (existing['email'] ?? '').toString().trim();
    final existingProvider = (existing['provider'] ?? '').toString().trim();

    if (displayName.isNotEmpty && existingName.isEmpty) {
      updates['fullName'] = displayName;
    }
    if (email.isNotEmpty && existingEmail.isEmpty) {
      updates['email'] = email;
    }
    if (photoUrl.isNotEmpty) {
      updates['photoUrl'] = photoUrl;
    }
    if (existingProvider.isEmpty) {
      updates['provider'] = 'google';
    }

    await docRef.set(updates, SetOptions(merge: true));
  }

  Future<bool> shouldGoToProfileForm(String uid) async {
    final snapshot = await _firestore.collection('users').doc(uid).get();
    if (!snapshot.exists) {
      return true;
    }

    final data = snapshot.data() ?? <String, dynamic>{};

    final hasFullName = _hasValue(data['fullName']);
    final hasEmail = _hasValue(data['email']);
    final hasPhone = _hasValue(data['phone']);
    final hasRole = _hasValue(data['role']);

    return !(hasFullName && hasEmail && hasPhone && hasRole);
  }

  bool requiresEmailVerification(User user) {
    final hasEmail = _hasValue(user.email);
    final hasPasswordProvider = user.providerData.any(
      (provider) => provider.providerId == EmailAuthProvider.PROVIDER_ID,
    );

    return hasEmail && hasPasswordProvider && !user.emailVerified;
  }

  Future<void> sendVerificationEmail(User user) async {
    if (!_hasValue(user.email)) {
      throw const AuthServiceException(
        message: 'This account does not have a valid email address.',
      );
    }

    if (!requiresEmailVerification(user)) {
      return;
    }

    try {
      await user.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      throw AuthServiceException(message: _firebaseAuthErrorMessage(e));
    } catch (_) {
      throw const AuthServiceException(
        message: 'Could not send verification email. Please try again.',
      );
    }
  }

  Future<User?> reloadCurrentUser() async {
    final user = _auth.currentUser;
    if (user == null) {
      return null;
    }

    await user.reload();
    return _auth.currentUser;
  }

  bool _hasValue(dynamic value) {
    return value != null && value.toString().trim().isNotEmpty;
  }

  String _firebaseAuthErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'network-request-failed':
        return 'Network error. Check your connection and try again.';
      case 'account-exists-with-different-credential':
        return 'This email is already linked to a different sign in method.';
      case 'invalid-credential':
        return 'Invalid Google credential. Please retry sign in.';
      case 'user-disabled':
        return 'This account has been disabled.';
      default:
        return e.message ?? 'Authentication failed. Please try again.';
    }
  }
}