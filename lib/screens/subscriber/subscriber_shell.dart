import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../models/user_model.dart';
import '../../services/session_controller.dart';
import '../../services/ticket_service.dart';
import '../../widgets/app_bar_actions.dart';
import '../shared/profile_screen.dart';
import 'log_complaint_screen.dart';
import 'ticket_list_tab.dart';

class SubscriberShell extends StatefulWidget {
  const SubscriberShell({super.key, required this.user});
  final UserModel user;
  @override
  State<SubscriberShell> createState() => _SubscriberShellState();
}

class _SubscriberShellState extends State<SubscriberShell> {
  int _tab = 0;
  late final TicketFeed _feed;

  @override
  void initState() {
    super.initState();
    _feed = TicketFeed(context.read<TicketService>().watchForUser(widget.user.uid));
  }

  @override
  void dispose() {
    _feed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.user;
    return Scaffold(
      appBar: AppBar(
          title: const Text('ZamtelDesk'),
          flexibleSpace: const AppBarGradient(),
          actions: [BellButton(user: u)]),
      body: IndexedStack(index: _tab, children: [
        TicketListTab(
            feed: _feed,
            filter: TicketFilter.all,
            email: u.fullName.isEmpty ? u.email : u.fullName,
            agentRequested: u.agentRequested),
        TicketListTab(feed: _feed, filter: TicketFilter.open, email: u.email),
        TicketListTab(feed: _feed, filter: TicketFilter.closed, email: u.email),
        ProfileScreen(user: u),
      ]),
      floatingActionButton: _tab == 3
          ? null
          : FloatingActionButton.extended(
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => LogComplaintScreen(user: u))),
              icon: const Icon(Icons.add),
              label: const Text('New Complaint', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _tab,
        onTap: (i) => setState(() => _tab = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.grid_view), label: 'All'),
          BottomNavigationBarItem(icon: Icon(Icons.hourglass_empty), label: 'Open'),
          BottomNavigationBarItem(icon: Icon(Icons.check_circle_outline), label: 'Closed'),
          BottomNavigationBarItem(icon: Icon(Icons.account_circle_outlined), label: 'Profile'),
        ],
      ),
    );
  }
}
