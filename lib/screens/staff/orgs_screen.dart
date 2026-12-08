import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../models/organisation_model.dart';
import '../../models/ticket_model.dart';
import '../../services/organisation_service.dart';
import '../../services/ticket_service.dart';
import '../../services/user_service.dart';
import '../../widgets/common.dart';

class OrgsScreen extends StatefulWidget {
  const OrgsScreen({super.key});
  @override
  State<OrgsScreen> createState() => _OrgsScreenState();
}

class _OrgsScreenState extends State<OrgsScreen> {
  late final Stream<List<OrganisationModel>> _orgs;
  late final Stream<List<TicketModel>> _tickets;
  final Set<String> _open = {};

  @override
  void initState() {
    super.initState();
    _orgs = context.read<OrganisationService>().watchAll();
    _tickets = context.read<TicketService>().watchAll();
  }

  Future<String?> _prompt(String title, String hint) async {
    final c = TextEditingController();
    final ok = await zdDialog<bool>(context,
        title: title,
        content: ZdField(controller: c, hint: hint),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('CANCEL', style: TextStyle(color: AppColors.primary))),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('ADD', style: TextStyle(color: AppColors.primary))),
        ]);
    return ok == true && c.text.trim().isNotEmpty ? c.text.trim() : null;
  }

  Future<void> _newOrg() async {
    final name = TextEditingController();
    final person = TextEditingController();
    final phone = TextEditingController();
    final email = TextEditingController();
    var type = kOrgTypes.first;
    var sla = SlaTier.standard;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setS) => AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Text('New Organisation',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              ZdField(controller: name, hint: 'Organisation name'),
              const SizedBox(height: 10),
              ZdField(controller: person, hint: 'Contact person'),
              const SizedBox(height: 10),
              ZdField(controller: phone, hint: 'Contact phone', keyboardType: TextInputType.phone),
              const SizedBox(height: 10),
              ZdField(
                  controller: email,
                  hint: 'Contact email (optional)',
                  keyboardType: TextInputType.emailAddress),
              const SizedBox(height: 14),
              Row(children: [
                const SizedBox(width: 60, child: Text('Type', style: TextStyle(color: AppColors.muted))),
                Expanded(
                  child: DropdownButton<String>(
                    value: type,
                    isExpanded: true,
                    dropdownColor: AppColors.surface,
                    items: [for (final t in kOrgTypes) DropdownMenuItem(value: t, child: Text(t))],
                    onChanged: (v) => setS(() => type = v ?? type),
                  ),
                ),
              ]),
              Row(children: [
                const SizedBox(width: 60, child: Text('SLA tier', style: TextStyle(color: AppColors.muted))),
                Expanded(
                  child: DropdownButton<SlaTier>(
                    value: sla,
                    isExpanded: true,
                    dropdownColor: AppColors.surface,
                    items: [
                      for (final s in SlaTier.values)
                        DropdownMenuItem(value: s, child: Text(s.labelWithHours))
                    ],
                    onChanged: (v) => setS(() => sla = v ?? sla),
                  ),
                ),
              ]),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('CANCEL', style: TextStyle(color: AppColors.primary))),
            TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('CREATE', style: TextStyle(color: AppColors.primary))),
          ],
        ),
      ),
    );
    if (ok == true && name.text.trim().isNotEmpty && mounted) {
      await context.read<OrganisationService>().create(OrganisationModel(
            id: '',
            name: name.text.trim(),
            type: type,
            sla: sla,
            contactPerson: person.text.trim(),
            contactPhone: phone.text.trim(),
            contactEmail: email.text.trim(),
          ));
    }
  }

  Future<void> _assignUser(OrganisationModel o) async {
    final email = await _prompt('Assign user to ${o.name}', 'User email address');
    if (email == null || !mounted) return;
    final u = await context.read<UserService>().findByEmail(email);
    if (!mounted) return;
    if (u == null) {
      snack(context, 'No user found with that email.', error: true);
      return;
    }
    await context.read<OrganisationService>().assignUser(o.id, u.uid, u.email);
  }

  Future<void> _delete(OrganisationModel o) async {
    final ok = await zdDialog<bool>(context,
        title: 'Delete organisation?',
        content: Text('${o.name} will be removed. Existing tickets are kept.',
            style: const TextStyle(color: AppColors.muted, fontSize: 13)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('CANCEL', style: TextStyle(color: AppColors.muted))),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('DELETE', style: TextStyle(color: AppColors.red))),
        ]);
    if (ok == true && mounted) await context.read<OrganisationService>().delete(o.id);
  }

  Widget _link(IconData i, String t, VoidCallback f) => TextButton.icon(
      onPressed: f,
      icon: Icon(i, size: 14, color: AppColors.primary),
      label: Text(t, style: const TextStyle(color: AppColors.primary, fontSize: 11.5)));

  Widget _label(String s) => Text(s,
      style: const TextStyle(color: AppColors.muted, fontSize: 10, letterSpacing: 1.3));

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      StreamBuilder<List<OrganisationModel>>(
        stream: _orgs,
        builder: (context, snap) {
          final orgs = snap.data ?? const <OrganisationModel>[];
          return StreamBuilder<List<TicketModel>>(
            stream: _tickets,
            builder: (context, ts) {
              final tickets = ts.data ?? const <TicketModel>[];
              return ListView(padding: const EdgeInsets.fromLTRB(14, 14, 14, 90), children: [
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Corporate Accounts',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text('${orgs.length} organisations registered.',
                          style: const TextStyle(color: AppColors.muted, fontSize: 11.5)),
                    ]),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await context.read<OrganisationService>().seedPresets();
                      if (mounted) snack(context, 'Preset organisations added.');
                    },
                    icon: const Icon(Icons.download, size: 14, color: AppColors.primary),
                    label: const Text('Seed Presets',
                        style: TextStyle(color: AppColors.primary, fontSize: 11)),
                    style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.primary),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                  ),
                ]),
                const SizedBox(height: 12),
                for (final o in orgs) _orgCard(o, tickets.where((t) => t.organisationId == o.id && t.isOpen).length),
              ]);
            },
          );
        },
      ),
      Positioned(
        right: 16,
        bottom: 16,
        child: FloatingActionButton.extended(
          onPressed: _newOrg,
          icon: const Icon(Icons.add),
          label: const Text('New Organisation', style: TextStyle(fontWeight: FontWeight.w700)),
        ),
      ),
    ]);
  }

  Widget _orgCard(OrganisationModel o, int openIssues) {
    final open = _open.contains(o.id);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border)),
      child: Column(children: [
        InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => setState(() => open ? _open.remove(o.id) : _open.add(o.id)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.field,
                    border: Border.all(color: AppColors.border)),
                child: const Icon(Icons.apartment, color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(o.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                  const SizedBox(height: 6),
                  Row(children: [
                    Pill(o.type, AppColors.muted),
                    const SizedBox(width: 6),
                    Pill(o.sla.labelWithHours, AppColors.primary),
                  ]),
                ]),
              ),
              Icon(open ? Icons.expand_less : Icons.expand_more, color: AppColors.muted),
            ]),
          ),
        ),
        if (open)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (o.contactPerson.isNotEmpty)
                _info(Icons.person_outline, 'Contact: ${o.contactPerson}'),
              if (o.contactPhone.isNotEmpty) _info(Icons.phone_outlined, 'Phone: ${o.contactPhone}'),
              if (o.contactEmail.isNotEmpty) _info(Icons.mail_outline, 'Email: ${o.contactEmail}'),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                    color: AppColors.background, borderRadius: BorderRadius.circular(8)),
                child: Row(children: [
                  Icon(openIssues == 0 ? Icons.check_circle_outline : Icons.error_outline,
                      size: 14, color: openIssues == 0 ? AppColors.primary : AppColors.amber),
                  const SizedBox(width: 8),
                  Text(openIssues == 0 ? 'No open issues' : '$openIssues open issue${openIssues == 1 ? '' : 's'}',
                      style: TextStyle(
                          fontSize: 11.5,
                          color: openIssues == 0 ? AppColors.primary : AppColors.amber)),
                ]),
              ),
              const SizedBox(height: 14),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                _label('SITES'),
                _link(Icons.add, 'Add site', () async {
                  final s = await _prompt('Add site', 'Site / branch / plant name');
                  if (s != null && mounted) await context.read<OrganisationService>().addSite(o.id, s);
                }),
              ]),
              if (o.sites.isEmpty)
                const Text('No sites registered yet.',
                    style: TextStyle(color: AppColors.muted, fontSize: 11.5))
              else
                for (final s in o.sites) _info(Icons.place_outlined, s),
              const SizedBox(height: 14),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                _label('USER MANAGEMENT'),
                _link(Icons.person_add_alt, 'Assign user', () => _assignUser(o)),
              ]),
              for (var i = 0; i < o.memberIds.length; i++)
                Row(children: [
                  Expanded(
                      child: Text(i < o.memberEmails.length ? o.memberEmails[i] : o.memberIds[i],
                          style: const TextStyle(fontSize: 11.5))),
                  IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.close, size: 16, color: AppColors.muted),
                      onPressed: () => context.read<OrganisationService>().removeUser(
                          o.id,
                          o.memberIds[i],
                          i < o.memberEmails.length ? o.memberEmails[i] : '')),
                ]),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => _delete(o),
                icon: const Icon(Icons.delete_outline, size: 16, color: AppColors.red),
                label: const Text('Delete organisation',
                    style: TextStyle(color: AppColors.red, fontWeight: FontWeight.w700)),
                style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                    side: const BorderSide(color: AppColors.red),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              ),
            ]),
          ),
      ]),
    );
  }

  Widget _info(IconData i, String t) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Icon(i, size: 14, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(child: Text(t, style: const TextStyle(fontSize: 11.5))),
        ]),
      );
}
