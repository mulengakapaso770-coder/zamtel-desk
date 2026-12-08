import 'package:flutter/material.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../models/ticket_model.dart';
import 'common.dart';

class TicketCard extends StatelessWidget {
  const TicketCard({super.key, required this.ticket, required this.staffView, required this.onTap});
  final TicketModel ticket;
  final bool staffView;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = ticket;
    final overdue = staffView && t.isOverdue;
    final edge = overdue ? AppColors.red : statusColor(t.status);
    final cat = categoryById(t.categoryID);
    Widget meta(IconData i, String s, Color c) => Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(children: [
            Icon(i, size: 13, color: c),
            const SizedBox(width: 6),
            Expanded(
                child: Text(s,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: c, fontSize: 11.5))),
          ]),
        );
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      // Flutter cannot round a border whose sides differ in colour, so the
      // coloured status edge is drawn as a strip inside a uniform border.
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: AppColors.tint(edge, .35))),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: edge, width: 5)),
              gradient: LinearGradient(
                  colors: [AppColors.tint(edge, .08), Colors.transparent],
                  stops: const [0, .6]),
            ),
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              IconTile(cat.icon, cat.color, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Flexible(
                      child: Text(t.reference,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 13, letterSpacing: .5)),
                    ),
                    const SizedBox(width: 6),
                    if (t.pendingSync) ...[const PendingSyncPill(), const SizedBox(width: 6)],
                    if (overdue) ...[const OverduePill(), const SizedBox(width: 6)],
                    const Spacer(),
                    StatusChip(t.status),
                  ]),
                  const SizedBox(height: 6),
                  Text(t.subject,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                  if (staffView) ...[
                    if (t.organisationName != null)
                      meta(Icons.business, t.organisationName!, AppColors.purple),
                    meta(Icons.person_outline, t.userEmail, AppColors.muted),
                  ] else
                    meta(cat.icon, cat.label, cat.color),
                  const SizedBox(height: 8),
                  Row(children: [
                    PriorityChip(t.priority),
                    const Spacer(),
                    const Icon(Icons.schedule, size: 12, color: AppColors.muted),
                    const SizedBox(width: 4),
                    Text(timeAgo(t.createdAt),
                        style: const TextStyle(color: AppColors.muted, fontSize: 11)),
                  ]),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
