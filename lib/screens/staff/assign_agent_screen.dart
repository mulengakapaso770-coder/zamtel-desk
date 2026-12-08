import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../models/ticket_model.dart';
import '../../models/user_model.dart';
import '../../services/session_controller.dart';
import '../../services/ticket_service.dart';
import '../../services/user_service.dart';
import '../../widgets/common.dart';

class _Candidate {
  final UserModel agent;
  final double? km;
  final int workload;
  _Candidate(this.agent, this.km, this.workload);
}

/// Admin picks from on-duty agents ranked by distance, then workload.
/// The ranking is a recommendation; the admin makes the final decision.
class AssignAgentScreen extends StatelessWidget {
  const AssignAgentScreen({super.key, required this.ticket});
  final TicketModel ticket;

  @override
  Widget build(BuildContext context) {
    final users = context.read<UserService>();
    final tickets = context.read<TicketService>();
    final me = context.read<SessionController>().user!;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Assign Agent'),
        flexibleSpace: const AppBarGradient(),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(28),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(56, 0, 16, 10),
              child: Text(ticket.subject,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 11)),
            ),
          ),
        ),
      ),
      body: StreamBuilder<List<UserModel>>(
        stream: users.watchOnDutyStaff(),
        builder: (context, agentsSnap) {
          return StreamBuilder<List<TicketModel>>(
            stream: tickets.watchAll(),
            builder: (context, tSnap) {
              final agents = agentsSnap.data ?? const <UserModel>[];
              final all = tSnap.data ?? const <TicketModel>[];
              if (agentsSnap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator(color: AppColors.primary));
              }
              if (agents.isEmpty) {
                return const EmptyState(
                    icon: Icons.person_off_outlined,
                    title: 'No agents on duty',
                    message:
                        'Agents must mark themselves on duty and share their location before they appear here.');
              }
              final cands = agents.map((a) {
                final km = (ticket.hasLocation && a.lat != null && a.lng != null)
                    ? distanceKm(ticket.lat!, ticket.lng!, a.lat!, a.lng!)
                    : null;
                final work = all
                    .where((t) => t.agentID == a.uid && t.isOpen)
                    .length;
                return _Candidate(a, km, work);
              }).toList()
                ..sort((a, b) {
                  if (a.km != null && b.km != null) {
                    final c = a.km!.compareTo(b.km!);
                    if (c != 0) return c;
                  } else if (a.km != null) {
                    return -1;
                  } else if (b.km != null) {
                    return 1;
                  }
                  return a.workload.compareTo(b.workload);
                });
              return ListView.builder(
                padding: const EdgeInsets.all(14),
                itemCount: cands.length,
                itemBuilder: (_, i) {
                  final c = cands[i];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: i == 0 ? AppColors.primary : AppColors.border)),
                    child: ListTile(
                      leading: CircleAvatar(
                          backgroundColor: AppColors.field,
                          child: Text(c.agent.email[0].toUpperCase(),
                              style: const TextStyle(color: AppColors.primary))),
                      title: Text(c.agent.email,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      subtitle: Text(
                          '${c.km == null ? 'Distance unknown' : '${c.km!.toStringAsFixed(1)} km away'}'
                          ' · ${c.workload} open ticket${c.workload == 1 ? '' : 's'}'
                          '${i == 0 && c.km != null ? ' · Nearest' : ''}',
                          style: const TextStyle(color: AppColors.muted, fontSize: 11.5)),
                      trailing: const Icon(Icons.chevron_right, color: AppColors.primary),
                      onTap: () async {
                        final ok = await zdDialog<bool>(context,
                            title: 'Assign ticket?',
                            content: Text('Assign ${ticket.reference} to ${c.agent.email}?',
                                style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                            actions: [
                              TextButton(
                                  onPressed: () => Navigator.pop(context, false),
                                  child: const Text('CANCEL',
                                      style: TextStyle(color: AppColors.muted))),
                              TextButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  child: const Text('ASSIGN',
                                      style: TextStyle(color: AppColors.primary))),
                            ]);
                        if (ok == true && context.mounted) {
                          try {
                            await tickets.assign(ticket,
                                agentId: c.agent.uid, agentEmail: c.agent.email, actor: me);
                            if (context.mounted) Navigator.pop(context);
                          } catch (e) {
                            if (context.mounted) snack(context, 'Could not assign: $e', error: true);
                          }
                        }
                      },
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
