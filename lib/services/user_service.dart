import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import 'location_service.dart';
import 'notify.dart';

class UserService {
  UserService(this._db);
  final FirebaseFirestore _db;

  Stream<List<UserModel>> watchAll() =>
      _db.collection('users').snapshots().map((s) {
        final l = s.docs.map(UserModel.fromFirestore).toList();
        l.sort((a, b) {
          final r = b.role.index.compareTo(a.role.index);
          return r != 0 ? r : a.email.compareTo(b.email);
        });
        return l;
      });

  Stream<List<UserModel>> watchOnDutyStaff() => _db
      .collection('users')
      .where('onDuty', isEqualTo: true)
      .snapshots()
      .map((s) => s.docs.map(UserModel.fromFirestore).where((u) => u.isStaff).toList());

  Future<void> setRole(String uid, UserRole role, {required String actorId}) {
    final batch = _db.batch();
    batch.update(_db.collection('users').doc(uid), {
      'role': role.value,
      'agentRequested': false,
      if (role == UserRole.subscriber) 'onDuty': false,
    });
    queueNotification(_db, batch,
        userID: uid,
        senderID: actorId,
        kind: 'ROLE',
        title: 'Your access has changed',
        message: 'You are now a ${role.label}. '
            '${role == UserRole.subscriber ? '' : 'Open ZamtelDesk to see your console.'}');
    return batch.commit();
  }

  Future<void> setDuty(String uid, bool onDuty, {LocationFix? fix}) =>
      _db.collection('users').doc(uid).update({
        'onDuty': onDuty,
        if (fix != null) 'location': GeoPoint(fix.lat, fix.lng),
        if (fix != null) 'locationUpdatedAt': FieldValue.serverTimestamp(),
      });

  Future<UserModel?> findByEmail(String email) async {
    final q = await _db
        .collection('users')
        .where('email', isEqualTo: email.trim())
        .limit(1)
        .get();
    return q.docs.isEmpty ? null : UserModel.fromFirestore(q.docs.first);
  }
}
