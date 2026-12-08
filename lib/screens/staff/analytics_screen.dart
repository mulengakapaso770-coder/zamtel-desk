import 'package:flutter/material.dart';
import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../models/ticket_model.dart';
import '../../services/session_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/sync_status.dart';

class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key, required this.feed, required this.uid});
  final TicketFeed feed;
  final String uid;

  Widget _tile(IconData i, int n, String label, {Color color = AppColors.primary, bool border = false}) =>
      Expanded(
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: AppGradients.soft(color),
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
                color: AppColors.tint(color, border ? .9 : .4), width: border ? 1.5 : 1),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            IconTile(i, color, size: 36),
            const SizedBox(height: 12),
            Text('$n', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: color)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 10.5)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: feed,
        builder: (context, _) {
          final all = feed.tickets;
          int count(TicketStatus s) => all.where((t) => t.status == s).length;
          final open = all.where((t) => t.isOpen).length;
          final now = DateTime.now();
          final overdue = all.where((t) => t.isOverdueAt(now)).length;
          // Resolving closes a ticket, so count by resolvedAt, not by status.
          final resolved = all.where((t) => t.resolvedAt != null).length;
          final done = all.where((t) => t.resolvedAt != null && t.createdAt != null).toList();
          final hrs = done.isEmpty
              ? 0.0
              : done
                      .map((t) => t.resolvedAt!.difference(t.createdAt!).inMinutes / 60)
                      .reduce((a, b) => a + b) /
                  done.length;
          Widget bar(String label, TicketStatus s, Color c) {
            final n = count(s);
            final pct = all.isEmpty ? 0.0 : n / all.length;
            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  Text('$n (${(pct * 100).round()}%)',
                      style: const TextStyle(color: AppColors.muted, fontSize: 11.5)),
                ]),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                      value: pct, minHeight: 6, color: c, backgroundColor: AppColors.field),
                ),
              ]),
            );
          }

          return ListView(padding: const EdgeInsets.all(16), children: [
            const Text('System Overview',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text('Live complaint statistics across all Zamtel subscribers.',
                style: TextStyle(color: AppColors.muted, fontSize: 12)),
            const SizedBox(height: 14),
            FirebaseSyncCard(uid: uid, staff: true),
            const SizedBox(height: 16),
            Row(children: [
              _tile(Icons.confirmation_number_outlined, all.length, 'Total Tickets',
                  color: AppColors.blue),
              const SizedBox(width: 12),
              _tile(Icons.assignment_late_outlined, open, 'Open', color: AppColors.amber, border: true),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              _tile(Icons.check_circle_outline, resolved, 'Resolved'),
              const SizedBox(width: 12),
              _tile(Icons.timer_off_outlined, overdue, 'Overdue (past SLA)',
                  color: overdue > 0 ? AppColors.red : AppColors.primary, border: overdue > 0),
            ]),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('STATUS DISTRIBUTION',
                    style: TextStyle(color: AppColors.muted, fontSize: 10.5, letterSpacing: 1.3)),
                const SizedBox(height: 14),
                bar('Received', TicketStatus.received, AppColors.blue),
                bar('In Progress', TicketStatus.inProgress, AppColors.amber),
                bar('Escalated', TicketStatus.escalated, AppColors.red),
                bar('Resolved (awaiting close)', TicketStatus.resolved, AppColors.cyan),
                bar('Closed', TicketStatus.closed, AppColors.primary),
              ]),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('COMPLAINTS BY CATEGORY',
                    style: TextStyle(color: AppColors.muted, fontSize: 10.5, letterSpacing: 1.3)),
                const SizedBox(height: 14),
                if (all.isEmpty)
                  const Text('No complaints yet.',
                      style: TextStyle(color: AppColors.muted, fontSize: 12)),
                for (final c in kCategories
                    .map((c) => (c, all.where((t) => t.categoryID == c.id).length))
                    .where((e) => e.$2 > 0)
                    .toList()
                  ..sort((a, b) => b.$2.compareTo(a.$2)))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(children: [
                      IconTile(c.$1.icon, c.$1.color, size: 30),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Expanded(
                                child: Text(c.$1.label,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600))),
                            Text('${c.$2}',
                                style: TextStyle(
                                    color: c.$1.color, fontSize: 12, fontWeight: FontWeight.w800)),
                          ]),
                          const SizedBox(height: 5),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                                value: c.$2 / all.length,
                                minHeight: 5,
                                color: c.$1.color,
                                backgroundColor: AppColors.field),
                          ),
                        ]),
                      ),
                    ]),
                  ),
              ]),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.primary, width: 1.2)),
              child: Row(children: [
                const Icon(Icons.speed, color: AppColors.primary, size: 30),
                const SizedBox(width: 14),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('AVERAGE RESOLUTION TIME',
                      style: TextStyle(color: AppColors.muted, fontSize: 10, letterSpacing: 1.2)),
                  const SizedBox(height: 4),
                  Text('${hrs.toStringAsFixed(1)} hrs',
                      style: const TextStyle(
                          color: AppColors.primary, fontSize: 22, fontWeight: FontWeight.w800)),
                ]),
              ]),
            ),
          ]);
        },
      );
}
