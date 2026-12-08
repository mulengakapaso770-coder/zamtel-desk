import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../models/user_model.dart';
import '../../services/location_service.dart';
import '../../services/session_controller.dart';
import '../../services/ticket_service.dart';
import '../../services/user_service.dart';
import '../../widgets/app_bar_actions.dart';
import '../shared/profile_screen.dart';
import 'analytics_screen.dart';
import 'orgs_screen.dart';
import 'queue_screen.dart';
import 'users_screen.dart';

class StaffShell extends StatefulWidget {
  const StaffShell({super.key, required this.user});
  final UserModel user;
  @override
  State<StaffShell> createState() => _StaffShellState();
}

class _StaffShellState extends State<StaffShell> {
  int _tab = 0;
  late final TicketFeed _feed;
  late final DutyController _duty;

  @override
  void initState() {
    super.initState();
    _feed = TicketFeed(context.read<TicketService>().watchAll());
    _duty = DutyController(
        widget.user, context.read<UserService>(), context.read<LocationService>());
  }

  @override
  void dispose() {
    _feed.dispose();
    _duty.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.user;
    final admin = u.isAdmin;
    final pages = <Widget>[
      QueueScreen(feed: _feed, me: u, mine: false),
      QueueScreen(feed: _feed, me: u, mine: true),
      if (admin) AnalyticsScreen(feed: _feed, uid: u.uid),
      if (admin) const UsersScreen(),
      if (admin) const OrgsScreen(),
      ProfileScreen(user: u),
    ];
    final items = <BottomNavigationBarItem>[
      const BottomNavigationBarItem(icon: Icon(Icons.move_to_inbox_outlined), label: 'Queue'),
      const BottomNavigationBarItem(icon: Icon(Icons.work_history_outlined), label: 'My Work'),
      if (admin) const BottomNavigationBarItem(icon: Icon(Icons.show_chart), label: 'Analytics'),
      if (admin) const BottomNavigationBarItem(icon: Icon(Icons.manage_accounts_outlined), label: 'Users'),
      if (admin) const BottomNavigationBarItem(icon: Icon(Icons.apartment), label: 'Orgs'),
      const BottomNavigationBarItem(icon: Icon(Icons.account_circle_outlined), label: 'Profile'),
    ];
    return ChangeNotifierProvider<DutyController>.value(
      value: _duty,
      child: Scaffold(
        appBar: AppBar(
          title: Text(admin ? 'Admin Console' : 'Agent Console'),
          flexibleSpace: const AppBarGradient(),
          actions: [
            const DutyChip(),
            BellButton(user: u),
          ],
        ),
        body: IndexedStack(index: _tab, children: pages),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _tab,
          onTap: (i) => setState(() => _tab = i),
          items: items,
        ),
      ),
    );
  }
}
