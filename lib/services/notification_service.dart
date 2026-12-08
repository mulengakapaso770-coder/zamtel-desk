import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../core/streams.dart';
import '../models/ticket_model.dart' show NotificationModel, NotificationAudience;
import '../models/user_model.dart';

const _channel = AndroidNotificationChannel(
  'zamteldesk_alerts',
  'Ticket alerts',
  description: 'New complaints, assignments and status changes',
  importance: Importance.high,
);

/// Stable 31-bit id for a notification document, so the same alert shown by
/// the live listener and by an FCM push replaces itself instead of doubling.
int notificationIdFor(String docId) {
  var h = 0x811c9dc5;
  for (final c in docId.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0x7fffffff;
  }
  return h;
}

/// Shows one system notification. Safe to call from a background isolate.
Future<void> showSystemNotification(
  FlutterLocalNotificationsPlugin plugin, {
  required String notifId,
  required String title,
  required String body,
  String? ticketDocId,
}) =>
    plugin.show(
      id: notificationIdFor(notifId),
      title: title,
      body: body,
      payload: ticketDocId,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.high,
          priority: Priority.high,
          icon: 'ic_notification',
          color: const Color(0xFF00C46A),
          styleInformation: BigTextStyleInformation(body),
        ),
      ),
    );

Future<FlutterLocalNotificationsPlugin> initLocalNotifications(
    {void Function(String? ticketDocId)? onTap}) async {
  final plugin = FlutterLocalNotificationsPlugin();
  await plugin.initialize(
    settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification')),
    onDidReceiveNotificationResponse: (r) => onTap?.call(r.payload),
  );
  await plugin
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(_channel);
  return plugin;
}

/// Notifications for ZamtelDesk.
///
/// * The app writes notification documents as part of every ticket action
///   (see services/notify.dart).
/// * While the user is signed in, [startAlerts] watches those documents and
///   raises an Android system notification for each new one.
/// * When Cloud Functions are deployed (Blaze plan), `onNotificationCreated`
///   also sends an FCM push so alerts arrive while the app is closed; this
///   class registers the device token for that.
class NotificationService {
  NotificationService(this._db, this._fcm);
  final FirebaseFirestore _db;
  final FirebaseMessaging _fcm;

  FlutterLocalNotificationsPlugin? _local;
  StreamSubscription<List<NotificationModel>>? _alertSub;
  final _taps = StreamController<String>.broadcast();

  /// Ticket ids from tapped notifications, to open the ticket.
  Stream<String> get taps => _taps.stream;

  CollectionReference<Map<String, dynamic>> get _col => _db.collection('notifications');

  Future<void> init() async {
    _local = await initLocalNotifications(onTap: (id) {
      if (id != null && id.isNotEmpty) _taps.add(id);
    });
    // Opened from a notification while the app was not running.
    final launch = await _local!.getNotificationAppLaunchDetails();
    final id = launch?.notificationResponse?.payload;
    if ((launch?.didNotificationLaunchApp ?? false) && id != null && id.isNotEmpty) {
      Future.delayed(const Duration(seconds: 1), () => _taps.add(id));
    }
    // Opened from an FCM notification (Cloud Functions deployed).
    FirebaseMessaging.onMessageOpenedApp.listen((m) {
      final t = m.data['ticketDocId'];
      if (t is String && t.isNotEmpty) _taps.add(t);
    });
  }

  Future<void> registerDevice(String uid) async {
    try {
      await _fcm.requestPermission();
      // getToken/onTokenRefresh return the classic FCM registration token that
      // functions/index.js sends to via admin.messaging().send({ token }).
      // The newer register()/onRegistered API yields an installation ID
      // instead, which would need a matching server-side change.
      // ignore: deprecated_member_use
      final token = await _fcm.getToken();
      if (token != null) await _saveToken(uid, token);
      // ignore: deprecated_member_use
      _fcm.onTokenRefresh.listen((t) => _saveToken(uid, t));
    } catch (_) {/* push is best-effort; in-app alerts still work */}
  }

  Future<void> _saveToken(String uid, String token) async {
    await _db.collection('users').doc(uid).update({'fcmToken': token});
    await _db.collection('sessions').doc(uid).set({
      'userID': uid,
      'deviceToken': token,
      'platform': 'android',
      'lastActive': FieldValue.serverTimestamp(),
      'isActive': true,
    }, SetOptions(merge: true));
  }

  /// Everything addressed to this user: personal notifications (including the
  /// original app's `userUid` ones) plus staff/admin broadcasts for their role.
  Stream<List<NotificationModel>> watch(UserModel u) => mergeQueries([
        _col.where('userID', isEqualTo: u.uid).orderBy('createdAt', descending: true).limit(100),
        _col.where('userUid', isEqualTo: u.uid),
        if (u.isStaff)
          _col.where('audience', isEqualTo: 'staff').orderBy('createdAt', descending: true).limit(100),
        if (u.isAdmin)
          _col.where('audience', isEqualTo: 'admin').orderBy('createdAt', descending: true).limit(50),
      ]).map((docs) {
        final l = docs.map(NotificationModel.fromFirestore).toList();
        l.sort((a, b) => (b.createdAt ?? DateTime.now())
            .compareTo(a.createdAt ?? DateTime.now()));
        return l;
      });

  Future<void> markRead(NotificationModel n, String uid) {
    if (n.isReadBy(uid)) return Future.value();
    return _col.doc(n.id).update(n.audience == NotificationAudience.user
        ? {'read': true}
        : {'readBy': FieldValue.arrayUnion([uid])});
  }

  Future<void> markAllRead(List<NotificationModel> list, String uid) async {
    final batch = _db.batch();
    var n = 0;
    for (final x in list.where((x) => !x.isReadBy(uid))) {
      batch.update(_col.doc(x.id), x.audience == NotificationAudience.user
          ? {'read': true}
          : {'readBy': FieldValue.arrayUnion([uid])});
      if (++n == 450) break; // batch limit is 500 writes
    }
    if (n > 0) await batch.commit();
  }

  /// Raises a system notification for each new unread notification that
  /// someone else triggered. Existing ones at sign-in are not re-announced.
  void startAlerts(UserModel u) {
    stopAlerts();
    final seen = <String>{};
    var first = true;
    _alertSub = watch(u).listen((list) {
      if (first) {
        seen.addAll(list.map((n) => n.id));
        first = false;
        return;
      }
      for (final n in list) {
        if (!seen.add(n.id)) continue;
        if (n.isReadBy(u.uid) || n.senderID == u.uid) continue;
        final plugin = _local;
        if (plugin == null) continue;
        showSystemNotification(plugin,
            notifId: n.id,
            title: n.title,
            body: n.message,
            ticketDocId: n.ticketDocId);
      }
    }, onError: (_) {});
  }

  void stopAlerts() {
    _alertSub?.cancel();
    _alertSub = null;
  }
}
