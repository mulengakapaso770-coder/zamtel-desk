import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../models/ticket_model.dart';
import '../../models/user_model.dart';
import '../../services/audit_service.dart';
import '../../services/session_controller.dart';
import '../../services/ticket_service.dart';
import '../../widgets/common.dart';
import '../staff/assign_agent_screen.dart';

class TicketDetailsScreen extends StatefulWidget {
  const TicketDetailsScreen({super.key, required this.ticketId});
  final String ticketId;
  @override
  State<TicketDetailsScreen> createState() => _TicketDetailsScreenState();
}

class _TicketDetailsScreenState extends State<TicketDetailsScreen> {
  final _comment = TextEditingController();
  late final Stream<TicketModel?> _ticket;
  // Created once; rebuilding it on every ticket snapshot would resubscribe.
  Stream<List<TimelineEntry>>? _timeline;

  @override
  void initState() {
    super.initState();
    _ticket = context.read<TicketService>().watchTicket(widget.ticketId);
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() f) async {
    try {
      await f();
    } catch (e) {
      if (mounted) snack(context, 'Action failed: $e', error: true);
    }
  }

  Future<void> _resolve(TicketModel t, UserModel me) async {
    final note = TextEditingController();
    final ok = await zdDialog<bool>(
      context,
      title: 'Resolve Ticket',
      content: ZdField(
          controller: note, hint: 'Resolution note for the customer...', maxLines: 3),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('CANCEL', style: TextStyle(color: AppColors.primary))),
        TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('RESOLVE', style: TextStyle(color: AppColors.primary))),
      ],
    );
    final text = note.text;
    if (ok == true && text.trim().isNotEmpty && mounted) {
      await _run(() => context.read<TicketService>().resolve(t, text, me));
    } else if (ok == true && mounted) {
      snack(context, 'Add a resolution note first.', error: true);
    }
  }

  Future<void> _close(TicketModel t, UserModel me) async {
    final note = TextEditingController();
    final ok = await zdDialog<bool>(
      context,
      title: 'Close Ticket',
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
            'Close ${t.reference}? This is the final step: confirm the customer\'s issue is fixed. '
            'The customer is notified and the ticket can no longer be changed.',
            style: const TextStyle(color: AppColors.muted, fontSize: 12)),
        const SizedBox(height: 12),
        ZdField(controller: note, hint: 'Closing remark (optional)', maxLines: 2),
      ]),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('CANCEL', style: TextStyle(color: AppColors.muted))),
        TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('CLOSE TICKET',
                style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800))),
      ],
    );
    final text = note.text;
    if (ok == true && mounted) {
      await _run(() => context.read<TicketService>().close(t, me, note: text));
      if (mounted) snack(context, '${t.reference} closed.');
    }
  }

  Future<void> _escalate(TicketModel t, UserModel me) async {
    final reason = TextEditingController();
    final ok = await zdDialog<bool>(
      context,
      title: 'Escalate Ticket',
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text(
            'Escalated tickets are flagged for urgent attention and raised to at least High priority. The customer is notified.',
            style: TextStyle(color: AppColors.muted, fontSize: 12)),
        const SizedBox(height: 12),
        ZdField(controller: reason, hint: 'Reason (optional)', maxLines: 2),
      ]),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('CANCEL', style: TextStyle(color: AppColors.muted))),
        TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('ESCALATE', style: TextStyle(color: AppColors.red))),
      ],
    );
    final text = reason.text;
    if (ok == true && mounted) {
      await _run(() => context.read<TicketService>().escalate(t, text, me));
    }
  }

  Future<void> _priority(TicketModel t, UserModel me) async {
    final p = await showDialog<Priority>(
      context: context,
      builder: (_) => SimpleDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Set priority', style: TextStyle(fontSize: 17)),
        children: [
          for (final p in Priority.values)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, p),
              child: Row(children: [
                Icon(p == t.priority ? Icons.radio_button_checked : Icons.radio_button_off,
                    color: priorityColor(p), size: 18),
                const SizedBox(width: 10),
                Text(p.label),
              ]),
            ),
        ],
      ),
    );
    if (p != null && p != t.priority && mounted) {
      await _run(() => context.read<TicketService>().setPriority(t, p, me));
    }
  }

  Widget _kv(IconData i, String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(i, size: 15, color: AppColors.primary),
          const SizedBox(width: 10),
          SizedBox(
              width: 92,
              child: Text(k, style: const TextStyle(color: AppColors.muted, fontSize: 11.5))),
          Expanded(
              child: Text(v,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12))),
        ]),
      );

  Widget _label(String s, {Color c = AppColors.muted}) => Text(s,
      style: TextStyle(color: c, fontSize: 10.5, letterSpacing: 1.3, fontWeight: FontWeight.w600));

  Widget _actionBtn(String text, IconData i, Color c, VoidCallback onTap) => OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(i, size: 15, color: c),
        label: Text(text, style: TextStyle(color: c, fontSize: 12, fontWeight: FontWeight.w700)),
        style: OutlinedButton.styleFrom(
            side: BorderSide(color: c),
            backgroundColor: AppColors.tint(c, .12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
      );

  Widget _stepHint(IconData i, Color c, String text) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
            color: AppColors.tint(c, .1),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.tint(c, .5))),
        child: Row(children: [
          Icon(i, size: 16, color: c),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: TextStyle(color: c, fontSize: 11.5))),
        ]),
      );

  Color _dot(String type) => switch (type) {
        'ASSIGNED' => AppColors.amber,
        'ESCALATED' => AppColors.red,
        'RESOLVED' => AppColors.cyan,
        'CLOSED' => AppColors.primary,
        'PRIORITY' => AppColors.purple,
        _ => AppColors.muted,
      };

  @override
  Widget build(BuildContext context) {
    final me = context.watch<SessionController>().user;
    final tickets = context.read<TicketService>();
    final audit = context.read<AuditService>();
    return Scaffold(
      appBar: AppBar(
          title: const Text('Ticket Details'), flexibleSpace: const AppBarGradient()),
      body: StreamBuilder<TicketModel?>(
        stream: _ticket,
        builder: (context, snap) {
          final t = snap.data;
          if (me == null || (t == null && snap.connectionState == ConnectionState.waiting)) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primary));
          }
          if (t == null) {
            return const EmptyState(
                icon: Icons.search_off, title: 'Ticket not found', message: 'It may have been removed.');
          }
          final staff = me.isStaff;
          _timeline ??= audit.watchTimeline(t.id, staff: staff, ownerId: t.userID);
          final cat = categoryById(t.categoryID);
          final border = statusColor(t.status);
          return Column(children: [
            Expanded(
              child: ListView(padding: const EdgeInsets.all(14), children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: border, width: 1.4)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Text(t.reference,
                          style: TextStyle(
                              color: border,
                              fontWeight: FontWeight.w800,
                              fontSize: 17,
                              letterSpacing: 1)),
                      StatusChip(t.status),
                    ]),
                    if (t.pendingSync || (staff && t.isOverdue)) ...[
                      const SizedBox(height: 8),
                      Wrap(spacing: 6, children: [
                        if (t.pendingSync) const PendingSyncPill(),
                        if (staff && t.isOverdue) const OverduePill(),
                      ]),
                    ],
                    const SizedBox(height: 10),
                    Text(t.subject,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    Row(children: [
                      IconTile(cat.icon, cat.color, size: 26),
                      const SizedBox(width: 8),
                      Expanded(
                          child: Text(cat.label,
                              style: TextStyle(
                                  color: cat.color, fontSize: 12, fontWeight: FontWeight.w600))),
                      PriorityChip(t.priority),
                    ]),
                  ]),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _label('DESCRIPTION'),
                    const SizedBox(height: 6),
                    Text(t.description, style: const TextStyle(fontSize: 13)),
                    const Divider(height: 22, color: AppColors.border),
                    if (t.locationLabel.isNotEmpty)
                      _kv(Icons.my_location, 'Location', t.locationLabel),
                    if (t.organisationName != null) ...[
                      _kv(Icons.business, 'Organisation', t.organisationName!),
                      if ((t.siteName ?? '').isNotEmpty) _kv(Icons.place_outlined, 'Site', t.siteName!),
                      if ((t.orgContact ?? '').isNotEmpty)
                        _kv(Icons.contact_phone_outlined, 'Org Contact', t.orgContact!),
                      if ((t.orgEmail ?? '').isNotEmpty)
                        _kv(Icons.mail_outline, 'Org Email', t.orgEmail!),
                    ],
                    _kv(Icons.person_outline, 'Logged by', t.userEmail),
                    _kv(Icons.schedule, 'Logged on', fmtDateTime(t.createdAt)),
                    if (t.isOpen && t.dueAt != null)
                      _kv(Icons.timer_outlined, 'Target by',
                          '${fmtDateTime(t.dueAt)} (${t.targetHours} h)'),
                    _kv(Icons.support_agent, 'Assigned to', t.agentEmail ?? 'Awaiting assignment'),
                    if (t.resolvedAt != null)
                      _kv(Icons.check_circle_outline, 'Resolved on', fmtDateTime(t.resolvedAt)),
                    if ((t.resolutionNote ?? '').isNotEmpty)
                      _kv(Icons.notes, 'Resolution', t.resolutionNote!),
                  ]),
                ),
                if (staff) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.amber, width: 1.2)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      _label('AGENT ACTIONS', c: AppColors.amber),
                      const SizedBox(height: 10),
                      if (t.status == TicketStatus.resolved)
                        _stepHint(Icons.info_outline, AppColors.cyan,
                            'Resolved. Close the ticket once the customer\'s issue is confirmed fixed.'),
                      if (t.status == TicketStatus.closed)
                        _stepHint(Icons.lock_outline, AppColors.primary,
                            'This ticket is closed. No further actions are needed.')
                      else
                      Wrap(spacing: 10, runSpacing: 10, children: [
                        if (t.agentID == null && t.isOpen)
                          _actionBtn('Assign to me', Icons.person_add_alt, AppColors.primary,
                              () => _run(() => tickets.assign(t,
                                  agentId: me.uid, agentEmail: me.email, actor: me))),
                        if (me.isAdmin && t.isOpen)
                          _actionBtn('Assign agent', Icons.groups_outlined, AppColors.purple,
                              () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => AssignAgentScreen(ticket: t)))),
                        if (t.status == TicketStatus.received)
                          _actionBtn('Start work', Icons.play_arrow, AppColors.amber,
                              () => _run(() => tickets.startWork(t, me))),
                        if (t.status == TicketStatus.inProgress ||
                            t.status == TicketStatus.escalated)
                          _actionBtn('Resolve', Icons.check, AppColors.cyan,
                              () => _resolve(t, me)),
                        if (t.status == TicketStatus.resolved)
                          _actionBtn('Close ticket', Icons.lock_outline, AppColors.primary,
                              () => _close(t, me)),
                        if (t.status == TicketStatus.received ||
                            t.status == TicketStatus.inProgress)
                          _actionBtn('Escalate', Icons.priority_high, AppColors.red,
                              () => _escalate(t, me)),
                        _actionBtn('Priority', Icons.flag_outlined, AppColors.purple,
                            () => _priority(t, me)),
                      ]),
                    ]),
                  ),
                ],
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _label('ACTIVITY TIMELINE'),
                    const SizedBox(height: 12),
                    StreamBuilder<List<TimelineEntry>>(
                      stream: _timeline,
                      builder: (context, s) {
                        final items = s.data ?? const <TimelineEntry>[];
                        return Column(children: [
                          for (final e in items)
                            IntrinsicHeight(
                              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                                SizedBox(
                                  width: 18,
                                  child: Column(children: [
                                    Container(
                                        margin: const EdgeInsets.only(top: 4),
                                        width: 10,
                                        height: 10,
                                        decoration: BoxDecoration(
                                            shape: BoxShape.circle, color: _dot(e.actionType))),
                                    Expanded(
                                        child: Container(width: 1.5, color: AppColors.border)),
                                  ]),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.only(bottom: 14),
                                    child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                              e.actionType == 'COMMENT'
                                                  ? 'Note: ${e.message}'
                                                  : e.message,
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.w600, fontSize: 12.5)),
                                          const SizedBox(height: 2),
                                          Text('${e.authorEmail} · ${fmtShort(e.timestamp)}',
                                              style: const TextStyle(
                                                  color: AppColors.muted, fontSize: 10.5)),
                                        ]),
                                  ),
                                ),
                              ]),
                            ),
                        ]);
                      },
                    ),
                  ]),
                ),
              ]),
            ),
            if (staff)
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
                  child: Row(children: [
                    Expanded(
                        child: ZdField(
                            controller: _comment, hint: 'Add a comment...', onSubmitted: (_) {})),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 50,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.black,
                            padding: EdgeInsets.zero,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                        onPressed: () async {
                          final text = _comment.text.trim();
                          if (text.isEmpty) return;
                          _comment.clear();
                          await _run(() => tickets.addComment(t, text, me));
                        },
                        child: const Icon(Icons.send),
                      ),
                    ),
                  ]),
                ),
              ),
          ]);
        },
      ),
    );
  }
}
