import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/streams.dart';
import '../models/organisation_model.dart';
import '../models/ticket_model.dart';
import '../models/user_model.dart';
import 'audit_service.dart';
import 'notify.dart';

class TicketService {
  TicketService(this._db, this._audit);
  final FirebaseFirestore _db;
  final AuditService _audit;

  CollectionReference<Map<String, dynamic>> get _tickets => _db.collection('tickets');

  // ---------- streams ----------
  // includeMetadataChanges lets the UI flip "Pending sync" off as soon as the
  // server acknowledges a write made while offline.
  Stream<List<TicketModel>> watchAll() =>
      _tickets.snapshots(includeMetadataChanges: true).map(_sorted);
  /// The subscriber's tickets, including ones logged with the original app
  /// (owner stored as createdByUid).
  Stream<List<TicketModel>> watchForUser(String uid) => mergeQueries([
        _tickets.where('userID', isEqualTo: uid),
        _tickets.where('createdByUid', isEqualTo: uid),
      ], includeMetadataChanges: true)
          .map((docs) => _sortList(docs.map(TicketModel.fromFirestore).toList()));
  Stream<TicketModel?> watchTicket(String id) => _tickets
      .doc(id)
      .snapshots(includeMetadataChanges: true)
      .map((d) => d.exists ? TicketModel.fromFirestore(d) : null);

  /// Open tickets first (highest priority, then newest); closed after, newest first.
  List<TicketModel> _sorted(QuerySnapshot<Map<String, dynamic>> s) =>
      _sortList(s.docs.map(TicketModel.fromFirestore).toList());

  List<TicketModel> _sortList(List<TicketModel> l) {
    int byDate(TicketModel a, TicketModel b) =>
        (b.createdAt ?? DateTime.now()).compareTo(a.createdAt ?? DateTime.now());
    l.sort((a, b) {
      if (a.isOpen != b.isOpen) return a.isOpen ? -1 : 1;
      if (a.isOpen) {
        final p = b.priority.rank.compareTo(a.priority.rank);
        if (p != 0) return p;
      }
      return byDate(a, b);
    });
    return l;
  }

  // ---------- create ----------
  static Priority floorFor(SlaTier? sla) => switch (sla) {
        SlaTier.critical => Priority.critical,
        SlaTier.priority => Priority.high,
        _ => Priority.low,
      };

  static const _offlineWait = Duration(seconds: 8);

  static String _newRef() {
    final r = Random.secure();
    final hex = List.generate(6, (_) => r.nextInt(16).toRadixString(16)).join();
    return 'TKT-${hex.toUpperCase()}';
  }

  /// Creates the ticket and returns its reference number. Corporate SLA tiers
  /// raise priority automatically; the client cannot lower it.
  Future<String> createTicket(TicketModel draft, {SlaTier? sla}) async {
    final floor = floorFor(sla);
    final prio = draft.priority.rank >= floor.rank ? draft.priority : floor;
    for (var attempt = 0; attempt < 3; attempt++) {
      final ref = _newRef();
      final ticket = TicketModel(
        id: ref,
        userID: draft.userID,
        userEmail: draft.userEmail,
        categoryID: draft.categoryID,
        subject: draft.subject,
        description: draft.description,
        priority: prio,
        locationLabel: draft.locationLabel,
        lat: draft.lat,
        lng: draft.lng,
        accuracy: draft.accuracy,
        plusCode: draft.plusCode,
        locationSource: draft.locationSource,
        organisationId: draft.organisationId,
        organisationName: draft.organisationName,
        orgContact: draft.orgContact,
        orgEmail: draft.orgEmail,
        siteName: draft.siteName,
        resolveTargetHours: sla?.hours,
      );
      final batch = _db.batch();
      batch.set(_tickets.doc(ref), ticket.toCreateMap());
      _audit.addToBatch(batch,
          ticket: ticket,
          actorId: draft.userID,
          actorEmail: draft.userEmail,
          actionType: 'CREATED',
          message: 'Complaint logged and queued for assignment.',
          newStatus: 'RECEIVED');
      queueNotification(_db, batch,
          userID: draft.userID,
          senderID: draft.userID,
          kind: 'RECEIVED',
          title: 'Complaint received',
          message: 'We have received your complaint. Reference: $ref.',
          ticket: ticket);
      queueNotification(_db, batch,
          audience: NotificationAudience.staff,
          senderID: draft.userID,
          kind: 'NEW_TICKET',
          title: 'New ${prio.label.toLowerCase()} priority complaint',
          message: '$ref · ${ticket.subject}'
              '${ticket.organisationName == null ? '' : ' · ${ticket.organisationName}'}',
          ticket: ticket);
      try {
        // Offline, commit() only completes once the server acknowledges it.
        // The write is already queued in the local cache and syncs on
        // reconnect, so stop waiting and hand back the reference.
        await batch.commit().timeout(_offlineWait, onTimeout: () {});
        return ref;
      } on FirebaseException catch (e) {
        // A reference collision looks like an update to someone else's ticket.
        if (e.code != 'permission-denied' || attempt == 2) rethrow;
      }
    }
    throw StateError('Could not allocate a ticket reference.');
  }

  // ---------- state machine ----------
  void _guard(TicketModel t, TicketStatus next) {
    if (!kTransitions[t.status]!.contains(next)) {
      throw StateError('Cannot move a ${t.status.label} ticket to ${next.label}.');
    }
  }

  Future<void> assign(TicketModel t,
      {required String agentId, required String agentEmail, required UserModel actor}) async {
    final startWork = t.status == TicketStatus.received;
    if (startWork) _guard(t, TicketStatus.inProgress);
    final batch = _db.batch();
    batch.update(_tickets.doc(t.id), {
      'agentID': agentId,
      'agentEmail': agentEmail,
      if (startWork) 'status': TicketStatus.inProgress.value,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    _audit.addToBatch(batch,
        ticket: t,
        actorId: actor.uid,
        actorEmail: actor.email,
        actionType: 'ASSIGNED',
        message: startWork
            ? 'Ticket assigned to $agentEmail and work has begun.'
            : 'Ticket reassigned to $agentEmail.',
        oldStatus: t.status.value,
        newStatus: startWork ? TicketStatus.inProgress.value : t.status.value);
    if (agentId != actor.uid) {
      queueNotification(_db, batch,
          userID: agentId,
          senderID: actor.uid,
          kind: 'ASSIGNED',
          title: 'Ticket assigned to you',
          message: '${t.reference} · ${t.subject} (${t.priority.label} priority)',
          ticket: t);
    }
    if (startWork) {
      _notifyOwner(batch, t, actor, 'IN_PROGRESS', 'Work in progress',
          'An agent is now working on your complaint ${t.reference}.');
    }
    await batch.commit();
  }

  /// Tells the customer about a status change on their ticket.
  void _notifyOwner(WriteBatch batch, TicketModel t, UserModel actor, String kind,
      String title, String message) {
    if (t.userID.isEmpty || t.userID == actor.uid) return;
    queueNotification(_db, batch,
        userID: t.userID,
        senderID: actor.uid,
        kind: kind,
        title: title,
        message: message,
        ticket: t);
  }

  Future<void> startWork(TicketModel t, UserModel actor) {
    if (t.agentID == null) {
      return assign(t, agentId: actor.uid, agentEmail: actor.email, actor: actor);
    }
    return assign(t, agentId: t.agentID!, agentEmail: t.agentEmail ?? '', actor: actor);
  }

  /// Flags the ticket for urgent attention and raises it to at least High.
  Future<void> escalate(TicketModel t, String reason, UserModel actor) async {
    _guard(t, TicketStatus.escalated);
    final raise = t.priority.rank < Priority.high.rank;
    final batch = _db.batch();
    batch.update(_tickets.doc(t.id), {
      'status': TicketStatus.escalated.value,
      if (raise) 'priority': Priority.high.value,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    _audit.addToBatch(batch,
        ticket: t,
        actorId: actor.uid,
        actorEmail: actor.email,
        actionType: 'ESCALATED',
        message: reason.trim().isEmpty
            ? 'Ticket escalated for urgent attention.'
            : 'Ticket escalated: ${reason.trim()}',
        oldStatus: t.status.value,
        newStatus: TicketStatus.escalated.value);
    _notifyOwner(batch, t, actor, 'ESCALATED', 'Complaint escalated',
        '${t.reference} has been escalated for urgent attention.');
    queueNotification(_db, batch,
        audience: NotificationAudience.staff,
        senderID: actor.uid,
        kind: 'ESCALATED',
        title: 'Ticket escalated',
        message: '${t.reference} · ${t.subject}'
            '${reason.trim().isEmpty ? '' : ' · ${reason.trim()}'}',
        ticket: t);
    await batch.commit();
  }

  Future<void> setPriority(TicketModel t, Priority p, UserModel actor) async {
    final batch = _db.batch();
    batch.update(_tickets.doc(t.id), {
      'priority': p.value,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    _audit.addToBatch(batch,
        ticket: t,
        actorId: actor.uid,
        actorEmail: actor.email,
        actionType: 'PRIORITY',
        message: 'Priority set to ${p.label}.');
    await batch.commit();
  }

  /// Resolves the ticket with a note. It stays Resolved until a staff member
  /// closes it with [close] at the end of the procedure.
  Future<void> resolve(TicketModel t, String note, UserModel actor) async {
    _guard(t, TicketStatus.resolved);
    final batch = _db.batch();
    batch.update(_tickets.doc(t.id), {
      'status': TicketStatus.resolved.value,
      'resolutionNote': note.trim(),
      'resolvedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      if (t.agentID == null) 'agentID': actor.uid,
      if (t.agentID == null) 'agentEmail': actor.email,
    });
    _audit.addToBatch(batch,
        ticket: t,
        actorId: actor.uid,
        actorEmail: actor.email,
        actionType: 'RESOLVED',
        message: note.trim(),
        oldStatus: t.status.value,
        newStatus: TicketStatus.resolved.value);
    _notifyOwner(batch, t, actor, 'RESOLVED', 'Complaint resolved',
        '${t.reference} has been resolved: ${note.trim()}');
    await batch.commit();
  }

  /// Final step: closes a resolved ticket.
  Future<void> close(TicketModel t, UserModel actor, {String note = ''}) async {
    _guard(t, TicketStatus.closed);
    final batch = _db.batch();
    batch.update(_tickets.doc(t.id), {
      'status': TicketStatus.closed.value,
      'closedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    _audit.addToBatch(batch,
        ticket: t,
        actorId: actor.uid,
        actorEmail: actor.email,
        actionType: 'CLOSED',
        message: note.trim().isEmpty
            ? 'Ticket closed.'
            : 'Ticket closed: ${note.trim()}',
        oldStatus: t.status.value,
        newStatus: TicketStatus.closed.value);
    _notifyOwner(batch, t, actor, 'CLOSED', 'Complaint closed',
        '${t.reference} has been closed. Thank you for using ZamtelDesk.');
    await batch.commit();
  }

  /// Internal staff comment (not visible to the customer).
  Future<void> addComment(TicketModel t, String text, UserModel actor) async {
    final batch = _db.batch();
    _audit.addToBatch(batch,
        ticket: t,
        actorId: actor.uid,
        actorEmail: actor.email,
        actionType: 'COMMENT',
        message: text.trim(),
        customerVisible: false);
    await batch.commit();
  }
}
