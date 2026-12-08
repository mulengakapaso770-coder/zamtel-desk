import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/constants.dart';
import '../models/organisation_model.dart';

class OrganisationService {
  OrganisationService(this._db);
  final FirebaseFirestore _db;
  CollectionReference<Map<String, dynamic>> get _col => _db.collection('organisations');

  Stream<List<OrganisationModel>> watchAll() => _col.snapshots().map((s) {
        final l = s.docs.map(OrganisationModel.fromFirestore).toList();
        l.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        return l;
      });

  Future<void> create(OrganisationModel o) => _col.add(o.toMap());
  Future<void> delete(String id) => _col.doc(id).delete();

  Future<void> addSite(String id, String site) =>
      _col.doc(id).update({'sites': FieldValue.arrayUnion([site.trim()])});

  Future<void> assignUser(String orgId, String uid, String email) => _col.doc(orgId).update({
        'memberIds': FieldValue.arrayUnion([uid]),
        'memberEmails': FieldValue.arrayUnion([email]),
      });

  Future<void> removeUser(String orgId, String uid, String email) => _col.doc(orgId).update({
        'memberIds': FieldValue.arrayRemove([uid]),
        'memberEmails': FieldValue.arrayRemove([email]),
      });

  /// Writes the preset corporate accounts (skipping any that exist) and the
  /// complaint categories.
  Future<void> seedPresets() async {
    final batch = _db.batch();
    for (final o in kPresetOrganisations) {
      final ref = _col.doc(o.id);
      if (!(await ref.get()).exists) batch.set(ref, o.toMap());
    }
    for (final c in kCategories) {
      batch.set(_db.collection('categories').doc(c.id),
          {'categoryName': c.label, 'description': c.label, 'isActive': true});
    }
    await batch.commit();
  }
}
