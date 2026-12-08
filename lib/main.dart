import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme.dart';
import 'firebase_options.dart';
import 'models/user_model.dart';
import 'screens/auth/login_screen.dart';
import 'screens/shared/ticket_details_screen.dart';
import 'screens/staff/staff_shell.dart';
import 'screens/subscriber/subscriber_shell.dart';
import 'services/audit_service.dart';
import 'services/auth_service.dart';
import 'services/location_service.dart';
import 'services/notification_service.dart';
import 'services/organisation_service.dart';
import 'services/session_controller.dart';
import 'services/ticket_service.dart';
import 'services/user_service.dart';
import 'widgets/common.dart';

/// FCM data message received while the app is in the background or closed
/// (sent by the onNotificationCreated Cloud Function on the Blaze plan).
/// Shown with the same id the in-app listener uses, so it never doubles up.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final d = message.data;
  if (d['notifId'] == null || message.notification != null) return;
  final plugin = await initLocalNotifications();
  await showSystemNotification(plugin,
      notifId: d['notifId'],
      title: d['title'] ?? 'ZamtelDesk',
      body: d['body'] ?? '',
      ticketDocId: d['ticketDocId']);
}

/// Used to open a ticket when a notification is tapped.
final navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  // Foreground FCM messages need no handling: the live Firestore listener
  // in NotificationService.startAlerts already raises the same alert.

  final db = FirebaseFirestore.instance;
  final notifications = NotificationService(db, FirebaseMessaging.instance);
  await notifications.init();
  notifications.taps.listen((ticketDocId) {
    if (FirebaseAuth.instance.currentUser == null) return;
    navigatorKey.currentState?.push(MaterialPageRoute(
        builder: (_) => TicketDetailsScreen(ticketId: ticketDocId)));
  });
  runApp(ZamtelDeskApp(db: db, notifications: notifications));
}

class ZamtelDeskApp extends StatelessWidget {
  const ZamtelDeskApp({super.key, required this.db, required this.notifications});
  final FirebaseFirestore db;
  final NotificationService notifications;

  @override
  Widget build(BuildContext context) {
    final audit = AuditService(db);
    final auth = AuthService(FirebaseAuth.instance, db);
    return MultiProvider(
      providers: [
        Provider<AuthService>.value(value: auth),
        Provider<AuditService>.value(value: audit),
        Provider<TicketService>.value(value: TicketService(db, audit)),
        Provider<UserService>.value(value: UserService(db)),
        Provider<OrganisationService>.value(value: OrganisationService(db)),
        Provider<NotificationService>.value(value: notifications),
        Provider<LocationService>.value(value: LocationService()),
        ChangeNotifierProvider<SessionController>(
            create: (_) => SessionController(auth, notifications)),
      ],
      child: MaterialApp(
        title: 'ZamtelDesk',
        navigatorKey: navigatorKey,
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const AuthGate(),
      ),
    );
  }
}

/// Chooses the interface for the signed-in role (FR-08).
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<SessionController>();
    if (s.loading) return const _Splash();
    if (!s.signedIn) return const LoginScreen();
    final u = s.user;
    // Signed in but no profile yet: normal for a moment during registration,
    // stuck if the users/<uid> document is missing or unreadable.
    if (u == null) return _Splash(signedIn: true, error: s.profileError);
    return u.role == UserRole.subscriber
        ? SubscriberShell(key: ValueKey(u.uid), user: u)
        : StaffShell(key: ValueKey('${u.uid}-${u.role.name}'), user: u);
  }
}

class _Splash extends StatelessWidget {
  const _Splash({this.signedIn = false, this.error});
  final bool signedIn;
  final String? error;
  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const ZdLogo(size: 110),
              const SizedBox(height: 24),
              if (error == null)
                const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.primary))
              else
                Text(error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
              if (signedIn) ...[
                const SizedBox(height: 28),
                TextButton(
                    onPressed: () => context.read<SessionController>().signOut(),
                    child: const Text('Sign out',
                        style: TextStyle(color: AppColors.primary))),
              ],
            ]),
          ),
        ),
      );
}
