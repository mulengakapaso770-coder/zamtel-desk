import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/ticket_model.dart';
import '../models/user_model.dart';
import 'notify.dart';

class AuthService {
  AuthService(this._auth, this._db);
  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  Stream<User?> get authChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  Stream<UserModel?> watchUser(String uid) => _db
      .collection('users')
      .doc(uid)
      .snapshots()
      .map((d) => d.exists ? UserModel.fromFirestore(d) : null);

  Future<void> signIn(String email, String password) =>
      _auth.signInWithEmailAndPassword(email: email.trim(), password: password);

  Future<void> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required bool requestAgent,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(), password: password);
    final user = cred.user!;
    try {
      final batch = _db.batch();
      batch.set(_db.collection('users').doc(user.uid), UserModel(
            uid: user.uid,
            email: email.trim(),
            fullName: fullName.trim(),
            phoneNumber: phone.trim(),
            role: UserRole.subscriber,
            agentRequested: requestAgent,
          ).toMap());
      if (requestAgent) {
        queueNotification(_db, batch,
            audience: NotificationAudience.admin,
            senderID: user.uid,
            kind: 'AGENT_REQUEST',
            title: 'Agent access requested',
            message: '${fullName.trim()} (${email.trim()}) wants to become a support agent. '
                'Review it in the Users tab.');
      }
      await batch.commit();
    } catch (e) {
      await user.delete();
      rethrow;
    }
  }

  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());

  Future<void> signOut() => _auth.signOut();

  Future<void> updateProfile(String uid, {required String fullName, required String phone}) =>
      _db.collection('users').doc(uid).update({
        'fullName': fullName.trim(),
        'phoneNumber': phone.trim(),
      });

  static String friendlyError(Object e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'email-already-in-use':
          return 'An account already exists for that email.';
        case 'wrong-password':
        case 'invalid-credential':
        case 'user-not-found':
        case 'invalid-email':
          return 'Incorrect email or password.';
        case 'weak-password':
          return 'Password is too weak. Use at least 6 characters.';
        case 'network-request-failed':
          return 'No connection. Check your data and try again.';
        case 'too-many-requests':
          return 'Too many attempts. Please try again later.';
      }
      return e.message ?? 'Something went wrong.';
    }
    return 'Something went wrong. Please try again.';
  }
}
