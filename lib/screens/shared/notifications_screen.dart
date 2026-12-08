import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../models/ticket_model.dart';
import '../../models/user_model.dart';
import '../../services/notification_service.dart';
import '../../widgets/common.dart';
import 'ticket_details_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, required this.user});
  final UserModel user;
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final Stream<List<NotificationModel>> _stream =
      context.read<NotificationService>().watch(widget.user);
  List<NotificationModel> _latest = const [];

  (IconData, Color) _style(String kind) => switch (kind) {
        'NEW_TICKET' => (Icons.fiber_new_rounded, AppColors.blue),
        'ASSIGNED' => (Icons.assignment_ind_rounded, AppColors.purple),
        'IN_PROGRESS' => (Icons.autorenew_rounded, AppColors.amber),
        'ESCALATED' => (Icons.priority_high_rounded, AppColors.red),
        'RESOLVED' => (Icons.task_alt_rounded, AppColors.cyan),
        'CLOSED' => (Icons.lock_rounded, AppColors.primary),
        'RECEIVED' => (Icons.inbox_rounded, AppColors.cyan),
        'ROLE' => (Icons.verified_user_rounded, AppColors.pink),
        'AGENT_REQUEST' => (Icons.person_add_alt_1_rounded, AppColors.amber),
        _ => (Icons.notifications_rounded, AppColors.primary),
      };

  Future<void> _open(NotificationModel n) async {
    final svc = context.read<NotificationService>();
    svc.markRead(n, widget.user.uid).catchError((_) {});
    final id = n.ticketDocId;
    if (id == null || id.isEmpty) return;
    await Navigator.push(
        context, MaterialPageRoute(builder: (_) => TicketDetailsScreen(ticketId: id)));
  }

  @override
  Widget build(BuildContext context) {
    final uid = widget.user.uid;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        flexibleSpace: const AppBarGradient(),
        actions: [
          TextButton.icon(
              onPressed: () async {
                await context.read<NotificationService>().markAllRead(_latest, uid);
                if (context.mounted) snack(context, 'All notifications marked as read.');
              },
              icon: const Icon(Icons.done_all, color: Colors.white, size: 18),
              label: const Text('Read all', style: TextStyle(color: Colors.white, fontSize: 12))),
        ],
      ),
      body: StreamBuilder<List<NotificationModel>>(
        stream: _stream,
        builder: (context, snap) {
          final list = _latest = snap.data ?? const <NotificationModel>[];
          if (snap.connectionState == ConnectionState.waiting && list.isEmpty) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primary));
          }
          if (list.isEmpty) {
            return EmptyState(
                icon: Icons.notifications_none,
                title: 'No notifications yet',
                message: widget.user.isStaff
                    ? "New complaints, assignments and escalations will appear here."
                    : "You'll be notified here whenever your complaint status changes.");
          }
          return ListView.separated(
            padding: const EdgeInsets.all(14),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final n = list[i];
              final unread = !n.isReadBy(uid);
              final (icon, color) = _style(n.kind);
              return Material(
                color: unread ? AppColors.surfaceHigh : AppColors.surface,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(
                        color: unread ? AppColors.tint(color, .7) : AppColors.border,
                        width: unread ? 1.3 : 1)),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => _open(n),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      IconTile(icon, color, size: 40),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Expanded(
                                child: Text(n.title,
                                    style: TextStyle(
                                        fontWeight: unread ? FontWeight.w800 : FontWeight.w600,
                                        fontSize: 13.5))),
                            if (unread)
                              Container(
                                  width: 9,
                                  height: 9,
                                  decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                          ]),
                          const SizedBox(height: 4),
                          Text(n.message,
                              style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
                          const SizedBox(height: 6),
                          Text(
                              [if (n.ticketID.isNotEmpty) n.ticketID, timeAgo(n.createdAt)]
                                  .join(' · '),
                              style: TextStyle(
                                  color: color, fontSize: 11, fontWeight: FontWeight.w600)),
                        ]),
                      ),
                    ]),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
