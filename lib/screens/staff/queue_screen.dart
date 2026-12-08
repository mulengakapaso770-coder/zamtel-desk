import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../models/ticket_model.dart';
import '../../models/user_model.dart';
import '../../services/session_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/ticket_card.dart';
import '../shared/ticket_details_screen.dart';

/// Queue (all tickets) and My Work (tickets assigned to me).
class QueueScreen extends StatefulWidget {
  const QueueScreen({super.key, required this.feed, required this.me, required this.mine});
  final TicketFeed feed;
  final UserModel me;
  final bool mine;
  @override
  State<QueueScreen> createState() => _QueueScreenState();
}

class _QueueScreenState extends State<QueueScreen> {
  TicketStatus? _status; // null = All
  bool _overdue = false; // "Overdue" filter (open and past SLA target)
  final _search = TextEditingController();
  String _q = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Widget _chip(String label, TicketStatus? s, {bool overdue = false}) {
    final sel = overdue ? _overdue : (!_overdue && _status == s);
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () => setState(() {
          _overdue = overdue;
          _status = overdue ? null : s;
        }),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: sel ? AppColors.primary : AppColors.field,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: sel ? AppColors.primary : AppColors.border),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (sel) ...[const Icon(Icons.check, size: 14, color: Colors.black), const SizedBox(width: 4)],
            Text(label,
                style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: sel ? Colors.black : AppColors.text)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final duty = context.watch<DutyController>();
    return AnimatedBuilder(
      animation: widget.feed,
      builder: (context, _) {
        final now = DateTime.now();
        var list = widget.feed.tickets.where((t) {
          if (widget.mine && t.agentID != widget.me.uid) return false;
          if (_overdue && !t.isOverdueAt(now)) return false;
          if (_status != null && t.status != _status) return false;
          return true;
        }).toList();
        if (_q.isNotEmpty) {
          final q = _q.toLowerCase();
          list = list
              .where((t) =>
                  t.reference.toLowerCase().contains(q) ||
                  t.subject.toLowerCase().contains(q) ||
                  t.userEmail.toLowerCase().contains(q))
              .toList();
        }
        return Column(children: [
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(14, 14, 14, 20), children: [
              if (!duty.onDuty && !widget.mine)
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                      color: AppColors.warnBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.amber)),
                  child: const Row(children: [
                    Icon(Icons.info_outline, size: 18, color: AppColors.amber),
                    SizedBox(width: 10),
                    Expanded(
                        child: Text(
                            "You are currently OFF DUTY. Tap 'OFF DUTY' in the top bar to go on duty and receive location-based assignments.",
                            style: TextStyle(color: AppColors.amber, fontSize: 11.5))),
                  ]),
                ),
              ZdField(
                  controller: _search,
                  hint: 'Search by reference, subject or customer...',
                  icon: Icons.search,
                  onChanged: (v) => setState(() => _q = v)),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  _chip('All', null),
                  _chip('Received', TicketStatus.received),
                  _chip('In Progress', TicketStatus.inProgress),
                  _chip('Escalated', TicketStatus.escalated),
                  _chip('Overdue', null, overdue: true),
                  _chip('Resolved', TicketStatus.resolved),
                  _chip('Closed', TicketStatus.closed),
                ]),
              ),
              const SizedBox(height: 14),
              if (!widget.feed.loaded)
                const Padding(
                    padding: EdgeInsets.only(top: 60),
                    child: Center(child: CircularProgressIndicator(color: AppColors.primary)))
              else if (list.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 60),
                  child: widget.mine
                      ? const EmptyState(
                          icon: Icons.assignment_outlined,
                          title: 'Nothing assigned',
                          message: 'Pick up a ticket from the queue and it will appear here.')
                      : const EmptyState(
                          icon: Icons.inbox_outlined,
                          title: 'Queue is clear',
                          message: 'There are no tickets matching this filter right now.'),
                )
              else
                for (final t in list)
                  TicketCard(
                    ticket: t,
                    staffView: true,
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => TicketDetailsScreen(ticketId: t.id))),
                  ),
            ]),
          ),
        ]);
      },
    );
  }
}
