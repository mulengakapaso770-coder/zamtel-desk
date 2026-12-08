import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/ticket_model.dart';

String _clip(String s, int max) => s.length <= max ? s : '${s.substring(0, max - 1)}…';

/// Adds a notification document to [batch]. The app shows these in the bell
/// and as system notifications; when Cloud Functions are deployed, the
/// `onNotificationCreated` function also delivers them as FCM push (+ SMS),
/// so they arrive even when the app is closed.
///
/// Exactly one of [userID] (a single recipient) or a staff/admin [audience]
/// is used.
void queueNotification(
  FirebaseFirestore db,
  WriteBatch batch, {
  String? userID,
  NotificationAudience audience = NotificationAudience.user,
  required String senderID,
  required String kind,
  required String title,
  required String message,
  TicketModel? ticket,
}) {
  assert((audience == NotificationAudience.user) == (userID != null));
  batch.set(db.collection('notifications').doc(), {
    if (userID != null) 'userID': userID,
    if (audience != NotificationAudience.user) 'audience': audience.name,
    'senderID': senderID,
    'kind': kind,
    // firestore.rules caps these at 120 / 600 characters.
    'title': _clip(title, 120),
    'message': _clip(message, 600),
    'ticketID': ticket?.reference,
    'ticketDocId': ticket?.id,
    'read': false,
    'readBy': <String>[],
    'createdAt': FieldValue.serverTimestamp(),
  });
}
