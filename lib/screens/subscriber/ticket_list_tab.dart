import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../services/session_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/ticket_card.dart';
import '../shared/ticket_details_screen.dart';

enum TicketFilter { all, open, closed }

class TicketListTab extends StatefulWidget {
  const TicketListTab(
      {super.key,
      required this.feed,
      required this.filter,
      required this.email,
      this.agentRequested = false});
  final TicketFeed feed;
  final TicketFilter filter;
  final String email;

  /// Shows the "agent access pending approval" banner on the home tab.
  final bool agentRequested;
  @override
  State<TicketListTab> createState() => _TicketListTabState();
}

class _TicketListTabState extends State<TicketListTab> {
  String _q = '';
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Widget _stat(String n, String label, IconData i) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
              color: Colors.white.withAlpha(38), borderRadius: BorderRadius.circular(12)),
          child: Row(children: [
            Icon(i, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Text(n,
                style: const TextStyle(
                    color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(width: 6),
            Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: widget.feed,
        builder: (context, _) {
          final all = widget.feed.tickets;
          var list = all.where((t) {
            switch (widget.filter) {
              case TicketFilter.all:
                return true;
              case TicketFilter.open:
                return t.isOpen;
              case TicketFilter.closed:
                return !t.isOpen;
            }
          }).toList();
          if (_q.isNotEmpty) {
            final q = _q.toLowerCase();
            list = list
                .where((t) =>
                    t.reference.toLowerCase().contains(q) || t.subject.toLowerCase().contains(q))
                .toList();
          }
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (widget.filter == TicketFilter.all)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: AppGradients.brand,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                            color: AppColors.tint(AppColors.primary, .25),
                            blurRadius: 16,
                            offset: const Offset(0, 6)),
                      ],
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Hello, ${widget.email}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 19, fontWeight: FontWeight.w800, color: Colors.white)),
                      const SizedBox(height: 4),
                      Text('${all.length} complaint${all.length == 1 ? '' : 's'} on record',
                          style: const TextStyle(color: Colors.white70, fontSize: 12)),
                      const SizedBox(height: 14),
                      Row(children: [
                        _stat('${all.where((t) => t.isOpen).length}', 'Open', Icons.hourglass_top),
                        const SizedBox(width: 10),
                        _stat('${all.where((t) => !t.isOpen).length}', 'Resolved',
                            Icons.check_circle_outline),
                      ]),
                    ]),
                  ),
                  if (widget.agentRequested)
                    Container(
                      margin: const EdgeInsets.only(top: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                          color: AppColors.warnBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.amber)),
                      child: const Row(children: [
                        Icon(Icons.hourglass_top, size: 18, color: AppColors.amber),
                        SizedBox(width: 10),
                        Expanded(
                            child: Text(
                                'Your agent access request is awaiting admin approval. The Agent Console opens automatically once approved.',
                                style: TextStyle(color: AppColors.amber, fontSize: 11.5))),
                      ]),
                    ),
                ]),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              child: ZdField(
                  controller: _search,
                  hint: 'Search by reference or subject...',
                  icon: Icons.search,
                  onChanged: (v) => setState(() => _q = v)),
            ),
            Expanded(
              child: !widget.feed.loaded
                  ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                  : list.isEmpty
                      ? const EmptyState(
                          icon: Icons.inbox_outlined,
                          title: 'No complaints here',
                          message:
                              'When you log a complaint it will appear here with a live status you can track at any time.')
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
                          itemCount: list.length,
                          itemBuilder: (_, i) => TicketCard(
                            ticket: list[i],
                            staffView: false,
                            onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) =>
                                        TicketDetailsScreen(ticketId: list[i].id))),
                          ),
                        ),
            ),
          ]);
        },
      );
}
