import 'package:cloud_firestore/cloud_firestore.dart';

enum TicketStatus { received, inProgress, escalated, resolved, closed }

extension TicketStatusX on TicketStatus {
  String get value => switch (this) {
        TicketStatus.received => 'RECEIVED',
        TicketStatus.inProgress => 'IN_PROGRESS',
        TicketStatus.escalated => 'ESCALATED',
        TicketStatus.resolved => 'RESOLVED',
        TicketStatus.closed => 'CLOSED',
      };
  String get label => switch (this) {
        TicketStatus.received => 'Received',
        TicketStatus.inProgress => 'In Progress',
        TicketStatus.escalated => 'Escalated',
        TicketStatus.resolved => 'Resolved',
        TicketStatus.closed => 'Closed',
      };
  bool get isOpen =>
      this == TicketStatus.received ||
      this == TicketStatus.inProgress ||
      this == TicketStatus.escalated;
  /// Case-insensitive: the original app stored lowercase ("closed",
  /// "in_progress"/"inProgress").
  static TicketStatus parse(String? v) {
    final n = (v ?? '').toUpperCase().replaceAll(RegExp(r'[\s-]'), '_');
    if (n == 'INPROGRESS') return TicketStatus.inProgress;
    return TicketStatus.values
        .firstWhere((s) => s.value == n, orElse: () => TicketStatus.received);
  }
}

enum Priority { low, medium, high, critical }

extension PriorityX on Priority {
  String get value => name.toUpperCase();
  String get label => switch (this) {
        Priority.low => 'Low',
        Priority.medium => 'Medium',
        Priority.high => 'High',
        Priority.critical => 'Critical',
      };
  String get hint => switch (this) {
        Priority.low => 'Minor, can wait',
        Priority.medium => 'Affecting my service',
        Priority.high => 'Urgent, need quick help',
        Priority.critical => 'Service completely down',
      };
  int get rank => index;
  static Priority parse(String? v) => Priority.values.firstWhere(
      (p) => p.value == (v ?? '').toUpperCase(),
      orElse: () => Priority.medium);
}

/// Allowed lifecycle order, enforced by TicketService.
const Map<TicketStatus, List<TicketStatus>> kTransitions = {
  TicketStatus.received: [TicketStatus.inProgress, TicketStatus.escalated],
  // Closing is a separate final step, only from Resolved.
  TicketStatus.inProgress: [TicketStatus.escalated, TicketStatus.resolved],
  TicketStatus.escalated: [TicketStatus.inProgress, TicketStatus.resolved],
  TicketStatus.resolved: [TicketStatus.closed],
  TicketStatus.closed: [],
};

DateTime? _ts(dynamic v) => v is Timestamp ? v.toDate() : null;

/// Category ids used by the original app that differ from kCategories.
const _legacyCategory = {'fiber': 'fibre', 'zamtelKwacha': 'kwacha'};

class TicketModel {
  /// Firestore document id. Equal to [reference] for tickets created by this
  /// app; a random id for tickets created by the original app.
  final String id;

  /// Customer-facing reference number, e.g. TKT-04B328.
  final String reference;
  final String userID;
  final String userEmail;
  final String? agentID;
  final String? agentEmail;
  final String categoryID;
  final String subject;
  final String description;
  final TicketStatus status;
  final Priority priority;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? resolvedAt;
  final String? resolutionNote;
  final String locationLabel;
  final double? lat;
  final double? lng;
  final double? accuracy;
  final String? plusCode;
  final String locationSource; // gps | manual
  final String? organisationId;
  final String? organisationName;
  final String? orgContact;
  final String? orgEmail;
  final String? siteName;
  final int? resolveTargetHours;

  /// True while this ticket has local writes not yet confirmed by the server
  /// (offline "queue and sync"). Firestore uploads them when back online.
  final bool pendingSync;

  /// Default resolution target for tickets without a corporate SLA.
  static const int kDefaultTargetHours = 48;

  const TicketModel({
    required this.id,
    String? reference,
    required this.userID,
    required this.userEmail,
    this.agentID,
    this.agentEmail,
    required this.categoryID,
    required this.subject,
    required this.description,
    this.status = TicketStatus.received,
    this.priority = Priority.medium,
    this.createdAt,
    this.updatedAt,
    this.resolvedAt,
    this.resolutionNote,
    this.locationLabel = '',
    this.lat,
    this.lng,
    this.accuracy,
    this.plusCode,
    this.locationSource = 'manual',
    this.organisationId,
    this.organisationName,
    this.orgContact,
    this.orgEmail,
    this.siteName,
    this.resolveTargetHours,
    this.pendingSync = false,
  }) : reference = reference ?? id;

  bool get isOpen => status.isOpen;
  bool get hasLocation => lat != null && lng != null;

  int get targetHours => resolveTargetHours ?? kDefaultTargetHours;
  DateTime? get dueAt => createdAt?.add(Duration(hours: targetHours));

  /// Open and past its SLA resolution target.
  bool isOverdueAt(DateTime now) {
    final due = dueAt;
    return isOpen && due != null && now.isAfter(due);
  }

  bool get isOverdue => isOverdueAt(DateTime.now());

  /// Reads both this app's schema and the original ZamtelDesk app's schema
  /// (createdByUid, assignedAgentUid, category, location, orgId, reference...).
  factory TicketModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    String? s(String a, [String? b]) {
      final v = d[a] ?? (b == null ? null : d[b]);
      return v is String ? v : null;
    }

    final cat = s('categoryID', 'category') ?? 'other';
    return TicketModel(
      id: doc.id,
      reference: s('reference') ?? doc.id,
      userID: s('userID', 'createdByUid') ?? '',
      userEmail: s('userEmail', 'createdByName') ?? '',
      agentID: s('agentID', 'assignedAgentUid'),
      agentEmail: s('agentEmail', 'assignedAgentName'),
      categoryID: _legacyCategory[cat] ?? cat,
      subject: d['subject'] ?? '',
      description: d['description'] ?? '',
      status: TicketStatusX.parse(d['status']),
      priority: PriorityX.parse(d['priority']),
      createdAt: _ts(d['createdAt']),
      updatedAt: _ts(d['updatedAt']),
      resolvedAt: _ts(d['resolvedAt']),
      resolutionNote: d['resolutionNote'],
      locationLabel: s('locationLabel', 'location') ?? '',
      lat: (d['lat'] as num?)?.toDouble(),
      lng: (d['lng'] as num?)?.toDouble(),
      accuracy: (d['accuracy'] as num?)?.toDouble(),
      plusCode: d['plusCode'],
      locationSource: d['locationSource'] ?? 'manual',
      organisationId: s('organisationId', 'orgId'),
      organisationName: s('organisationName', 'orgName'),
      orgContact: d['orgContact'],
      orgEmail: d['orgEmail'],
      siteName: d['siteName'],
      resolveTargetHours: (d['resolveTargetHours'] as num?)?.toInt(),
      pendingSync: doc.metadata.hasPendingWrites,
    );
  }

  /// Map used when a subscriber creates a ticket.
  Map<String, dynamic> toCreateMap() => {
        'reference': reference,
        'userID': userID,
        'userEmail': userEmail,
        'agentID': null,
        'agentEmail': null,
        'categoryID': categoryID,
        'subject': subject,
        'description': description,
        'status': TicketStatus.received.value,
        'priority': priority.value,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'locationLabel': locationLabel,
        'lat': lat,
        'lng': lng,
        'accuracy': accuracy,
        'plusCode': plusCode,
        'locationSource': locationSource,
        'organisationId': organisationId,
        'organisationName': organisationName,
        'orgContact': orgContact,
        'orgEmail': orgEmail,
        'siteName': siteName,
        'resolveTargetHours': resolveTargetHours,
      };

  TicketModel copyWith({Priority? priority, String? subject, String? description}) =>
      TicketModel(
        id: id, reference: reference, userID: userID, userEmail: userEmail, agentID: agentID,
        agentEmail: agentEmail, categoryID: categoryID,
        subject: subject ?? this.subject,
        description: description ?? this.description,
        status: status, priority: priority ?? this.priority,
        createdAt: createdAt, updatedAt: updatedAt, resolvedAt: resolvedAt,
        resolutionNote: resolutionNote, locationLabel: locationLabel,
        lat: lat, lng: lng, accuracy: accuracy, plusCode: plusCode,
        locationSource: locationSource, organisationId: organisationId,
        organisationName: organisationName, orgContact: orgContact,
        orgEmail: orgEmail, siteName: siteName,
        resolveTargetHours: resolveTargetHours,
        pendingSync: pendingSync,
      );
}

class TimelineEntry {
  final String id;
  final String message;
  final String authorEmail;
  final String actionType; // CREATED ASSIGNED PRIORITY RESOLVED CLOSED COMMENT
  final DateTime? timestamp;
  final int seq;
  const TimelineEntry({
    required this.id,
    required this.message,
    required this.authorEmail,
    required this.actionType,
    this.timestamp,
    this.seq = 0,
  });

  factory TimelineEntry.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return TimelineEntry(
      id: doc.id,
      message: d['message'] ?? '',
      authorEmail: d['agentEmail'] ?? '',
      actionType: d['actionType'] ?? '',
      timestamp: _ts(d['timestamp']),
      seq: (d['seq'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Who a notification is for: one user, or every staff member / admin.
enum NotificationAudience { user, staff, admin }

class NotificationModel {
  final String id;
  final String title;
  final String message;
  final String ticketID; // reference shown to people, e.g. TKT-04B328
  final String? ticketDocId; // Firestore id, to open the ticket
  final String kind; // NEW_TICKET ASSIGNED STATUS ESCALATED RESOLVED ROLE AGENT_REQUEST
  final String? senderID;
  final NotificationAudience audience;
  final bool read; // for single-user notifications
  final List<String> readBy; // for staff/admin broadcasts
  final DateTime? createdAt;
  const NotificationModel({
    required this.id,
    required this.title,
    required this.message,
    required this.ticketID,
    this.ticketDocId,
    this.kind = 'STATUS',
    this.senderID,
    this.audience = NotificationAudience.user,
    required this.read,
    this.readBy = const [],
    this.createdAt,
  });

  bool isReadBy(String uid) =>
      audience == NotificationAudience.user ? read : readBy.contains(uid);

  /// Also reads the original app's fields (body, reference/ticketId).
  factory NotificationModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return NotificationModel(
      id: doc.id,
      title: d['title'] ?? '',
      message: d['message'] ?? d['body'] ?? '',
      ticketID: d['ticketID'] ?? d['reference'] ?? d['ticketId'] ?? '',
      ticketDocId: d['ticketDocId'] ?? d['ticketId'],
      kind: d['kind'] ?? 'STATUS',
      senderID: d['senderID'],
      audience: switch (d['audience']) {
        'staff' => NotificationAudience.staff,
        'admin' => NotificationAudience.admin,
        _ => NotificationAudience.user,
      },
      read: d['read'] == true,
      readBy: List<String>.from(d['readBy'] ?? const []),
      createdAt: _ts(d['createdAt']),
    );
  }
}
