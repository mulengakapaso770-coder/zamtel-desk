import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/ticket_model.dart';

/// Writes the immutable audit trail (NFR-05). Entries are never updated.
class AuditService {
  AuditService(this._db);
  final FirebaseFirestore _db;

  void addToBatch(
    WriteBatch batch, {
    required TicketModel ticket,
    required String actorId,
    required String actorEmail,
    required String actionType,
    required String message,
    String? oldStatus,
    String? newStatus,
    bool customerVisible = true,
    int seq = 0,
  }) {
    batch.set(_db.collection('audit_log').doc(), {
      'ticketID': ticket.id,
      'ownerID': ticket.userID,
      'agentID': actorId,
      'agentEmail': actorEmail,
      'actionType': actionType,
      'oldStatus': oldStatus,
      'newStatus': newStatus,
      'message': message,
      'customerVisible': customerVisible,
      'seq': seq,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<TimelineEntry>> watchTimeline(String ticketId,
      {required bool staff, required String ownerId}) {
    Query<Map<String, dynamic>> q =
        _db.collection('audit_log').where('ticketID', isEqualTo: ticketId);
    if (!staff) {
      q = q
          .where('ownerID', isEqualTo: ownerId)
          .where('customerVisible', isEqualTo: true);
    }
    return q.snapshots().map((s) {
      final l = s.docs.map(TimelineEntry.fromFirestore).toList();
      l.sort((a, b) {
        final ta = a.timestamp ?? DateTime.now();
        final tb = b.timestamp ?? DateTime.now();
        final c = ta.compareTo(tb);
        return c != 0 ? c : a.seq.compareTo(b.seq);
      });
      return l;
    });
  }

  /// Aggregate figures for ZICTA-style compliance reporting.
  Future<Map<String, dynamic>> generateComplianceReport() async {
    final snap = await _db.collection('tickets').get();
    final all = snap.docs.map(TicketModel.fromFirestore).toList();
    final done = all.where((t) => t.resolvedAt != null && t.createdAt != null);
    final hrs = done.isEmpty
        ? 0.0
        : done
                .map((t) => t.resolvedAt!.difference(t.createdAt!).inMinutes / 60)
                .reduce((a, b) => a + b) /
            done.length;
    return {
      'total': all.length,
      'open': all.where((t) => t.isOpen).length,
      'resolved': done.length,
      'avgResolutionHours': hrs,
    };
  }
}
