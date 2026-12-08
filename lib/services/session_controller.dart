import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/ticket_model.dart';
import '../models/user_model.dart';
import 'auth_service.dart';
import 'location_service.dart';
import 'notification_service.dart';
import 'user_service.dart';

/// Holds the signed-in Firebase user and their Firestore profile (role).
class SessionController extends ChangeNotifier {
  SessionController(this._auth, this._notifications) {
    _authSub = _auth.authChanges.listen(_onAuth);
  }
  final AuthService _auth;
  final NotificationService _notifications;
  StreamSubscription<User?>? _authSub;
  StreamSubscription<UserModel?>? _userSub;

  bool loading = true;
  bool signedIn = false;
  UserModel? user;
  String? _registeredFor;
  String? _alertsFor;

  void _onAuth(User? u) {
    _userSub?.cancel();
    signedIn = u != null;
    if (u == null) {
      user = null;
      loading = false;
      _registeredFor = null;
      _alertsFor = null;
      _notifications.stopAlerts();
      notifyListeners();
      return;
    }
    loading = true;
    notifyListeners();
    _userSub = _auth.watchUser(u.uid).listen((m) {
      user = m;
      loading = false;
      profileError = null;
      if (m != null && _registeredFor != m.uid) {
        _registeredFor = m.uid;
        _notifications.registerDevice(m.uid);
      }
      // (Re)start system alerts when the user or their role changes, since
      // the role decides which staff/admin broadcasts they receive.
      final key = m == null ? null : '${m.uid}:${m.role.name}';
      if (key != null && key != _alertsFor) {
        _alertsFor = key;
        _notifications.startAlerts(m!);
      }
      notifyListeners();
    }, onError: (Object e) {
      // e.g. rules not deployed yet, or the profile cannot be read.
      user = null;
      loading = false;
      profileError = 'Could not load your profile ($e).';
      notifyListeners();
    });
  }

  /// Set when the signed-in user's Firestore profile failed to load.
  String? profileError;

  Future<void> signOut() => _auth.signOut();

  @override
  void dispose() {
    _authSub?.cancel();
    _userSub?.cancel();
    _notifications.stopAlerts();
    super.dispose();
  }
}

/// Subscribes once to a ticket stream and shares the result with several tabs.
class TicketFeed extends ChangeNotifier {
  TicketFeed(Stream<List<TicketModel>> stream) {
    _sub = stream.listen((l) {
      tickets = l;
      loaded = true;
      notifyListeners();
    }, onError: (_) {
      loaded = true;
      notifyListeners();
    });
  }
  late final StreamSubscription<List<TicketModel>> _sub;
  List<TicketModel> tickets = const [];
  bool loaded = false;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

/// On/off duty toggle for staff, with periodic location updates while on duty.
class DutyController extends ChangeNotifier {
  DutyController(this.user, this._users, this._location) {
    onDuty = user.onDuty;
    if (onDuty) _startTimer();
  }
  final UserModel user;
  final UserService _users;
  final LocationService _location;
  bool onDuty = false;
  bool busy = false;
  Timer? _timer;

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(minutes: 2), (_) async {
      try {
        final fix = await _location.getFix();
        await _users.setDuty(user.uid, true, fix: fix);
      } catch (_) {}
    });
  }

  /// Returns an error message, or null on success.
  Future<String?> toggle() async {
    if (busy) return null;
    busy = true;
    notifyListeners();
    try {
      if (!onDuty) {
        final fix = await _location.getFix();
        await _users.setDuty(user.uid, true, fix: fix);
        onDuty = true;
        _startTimer();
      } else {
        await _users.setDuty(user.uid, false);
        onDuty = false;
        _timer?.cancel();
      }
      return null;
    } on LocationException catch (e) {
      return '${e.message} Location is needed to go on duty.';
    } catch (_) {
      return 'Could not change duty status.';
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
