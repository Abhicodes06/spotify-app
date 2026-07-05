import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../core/constants/collections.dart';
import '../models/user_model.dart';

class AuthService {
  AuthService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    GoogleSignIn? googleSignIn,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance,
        _googleSignIn = googleSignIn ?? GoogleSignIn();

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final GoogleSignIn _googleSignIn;

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<UserCredential> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final cred =
        await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
    await cred.user?.updateDisplayName(displayName.trim());
    await ensureUserFirestoreDoc(
      cred.user!.uid,
      email: cred.user!.email ?? email.trim(),
      name: displayName.trim(),
      photoUrl: cred.user!.photoURL ?? '',
    );
    return cred;
  }

  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) =>
      _auth.signInWithEmailAndPassword(email: email.trim(), password: password);

  Future<UserCredential?> signInWithGoogle() async {
    if (kIsWeb) {
      throw UnsupportedError(
        'Configure Google Sign-In for web separately (Firebase web client Id).',
      );
    }

    try {
      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null;

      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      final userCred = await _auth.signInWithCredential(credential);
      await ensureUserFirestoreDoc(
        userCred.user!.uid,
        email: userCred.user?.email ?? '',
        name: userCred.user?.displayName ?? googleUser.displayName ?? 'Listener',
        photoUrl: userCred.user?.photoURL ?? googleUser.photoUrl ?? '',
      );
      return userCred;
    } catch (e) {
      await _googleSignIn.signOut();
      rethrow;
    }
  }

  Future<void> ensureUserFirestoreDoc(
    String uid, {
    required String email,
    required String name,
    required String photoUrl,
    String role = UserRoles.user,
  }) async {
    final doc = _firestore.collection(FbCollections.users).doc(uid);
    final snap = await doc.get();
    final now = FieldValue.serverTimestamp();
    if (!snap.exists) {
      await doc.set({
        'name': name,
        'email': email,
        'photoUrl': photoUrl,
        'role': role,
        'isBlocked': false,
        'createdAt': now,
      });
    }
  }

  Stream<UserModel?> profileStream(String? uid) {
    if (uid == null || uid.isEmpty) {
      return const Stream.empty();
    }
    return _firestore
        .collection(FbCollections.users)
        .doc(uid)
        .snapshots()
        .map((d) => d.exists ? UserModel.fromDoc(d) : null);
  }

  Future<void> updateProfile({
    required String uid,
    String? name,
    String? photoUrl,
  }) async {
    final data = <String, dynamic>{
      if (name != null) 'name': name,
      if (photoUrl != null) 'photoUrl': photoUrl,
    };
    if (data.isEmpty) return;
    await _firestore.collection(FbCollections.users).doc(uid).update(data);
    final u = _auth.currentUser;
    if (u != null) {
      if (name != null) await u.updateDisplayName(name);
      if (photoUrl != null) await u.updatePhotoURL(photoUrl);
    }
  }

  Future<void> signOut() async {
    await Future.wait([
      _auth.signOut(),
      _googleSignIn.signOut(),
    ]);
  }
}
