import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../models/organisation_model.dart';
import '../../models/ticket_model.dart';
import '../../models/user_model.dart';
import '../../services/location_service.dart';
import '../../services/organisation_service.dart';
import '../../services/ticket_service.dart';
import '../../widgets/common.dart';

class LogComplaintScreen extends StatefulWidget {
  const LogComplaintScreen({super.key, required this.user});
  final UserModel user;
  @override
  State<LogComplaintScreen> createState() => _LogComplaintScreenState();
}

class _LogComplaintScreenState extends State<LogComplaintScreen> {
  final _subject = TextEditingController();
  final _description = TextEditingController();
  final _location = TextEditingController();
  String _category = kCategories.first.id;
  Priority _priority = Priority.medium;
  OrganisationModel? _org; // null = individual / standard subscriber
  bool _sme = false;
  String? _site;
  LocationFix? _fix;
  bool _locating = false;
  bool _submitting = false;
  List<OrganisationModel> _orgs = const [];

  StreamSubscription<List<OrganisationModel>>? _orgSub;

  @override
  void initState() {
    super.initState();
    _orgSub = context.read<OrganisationService>().watchAll().listen((l) {
      if (mounted) setState(() => _orgs = l);
    }, onError: (_) {});
    _locate();
  }

  @override
  void dispose() {
    _orgSub?.cancel();
    _subject.dispose();
    _description.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _locate() async {
    setState(() => _locating = true);
    try {
      final fix = await context.read<LocationService>().getFix();
      if (!mounted) return;
      setState(() {
        _fix = fix;
        _location.text = fix.label;
      });
    } on LocationException catch (e) {
      if (mounted) snack(context, '${e.message} Type your location instead.', error: true);
    } catch (_) {
      if (mounted) snack(context, 'Could not get GPS location. Type it instead.', error: true);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _submit() async {
    if (_subject.text.trim().isEmpty || _description.text.trim().isEmpty) {
      snack(context, 'Please enter a subject and a description.', error: true);
      return;
    }
    if (_location.text.trim().isEmpty) {
      snack(context, 'Please share or type your location.', error: true);
      return;
    }
    setState(() => _submitting = true);
    try {
      // A typed location that differs from the GPS label is recorded as manual.
      final gps = _fix != null && _location.text.trim() == _fix!.label;
      final draft = TicketModel(
        id: '',
        userID: widget.user.uid,
        userEmail: widget.user.email,
        categoryID: _category,
        subject: _subject.text.trim(),
        description: _description.text.trim(),
        priority: _priority,
        locationLabel: _location.text.trim(),
        lat: gps ? _fix!.lat : null,
        lng: gps ? _fix!.lng : null,
        accuracy: gps ? _fix!.accuracy : null,
        plusCode: gps ? _fix!.plusCode : null,
        locationSource: gps ? 'gps' : 'manual',
        organisationId: _org?.id,
        organisationName: _org?.name ?? (_sme ? 'Small Business / SME' : null),
        orgContact: _org?.contactLine,
        orgEmail: _org?.contactEmail,
        siteName: _site,
      );
      final ref = await context.read<TicketService>().createTicket(draft, sla: _org?.sla);
      if (!mounted) return;
      await zdDialog<void>(
        context,
        title: 'Complaint Logged',
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Your reference number is',
              style: TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.primary)),
            child: Text(ref,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2)),
          ),
          const SizedBox(height: 12),
          const Text(
              'You will receive push notifications at each stage of resolution. No need to call 109.',
              style: TextStyle(color: AppColors.muted, fontSize: 12)),
        ]),
        actions: [
          ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary, foregroundColor: Colors.black),
              child: const Text('DONE', style: TextStyle(fontWeight: FontWeight.w800))),
        ],
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) snack(context, 'Could not submit complaint: $e', error: true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Widget _label(String s) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 8),
        child: Text(s, style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
      );

  Widget _dropdown<T>({required T value, required List<DropdownMenuItem<T>> items, required ValueChanged<T?> onChanged}) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
            color: AppColors.field,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border)),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<T>(
            value: value,
            isExpanded: true,
            dropdownColor: AppColors.surface,
            iconEnabledColor: AppColors.primary,
            style: const TextStyle(color: AppColors.text, fontSize: 13),
            items: items,
            onChanged: onChanged,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    const indiv = '__individual__';
    const sme = '__sme__';
    final orgValue = _org?.id ?? (_sme ? sme : indiv);
    return Scaffold(
      appBar: AppBar(
          title: const Text('Log a Complaint'), flexibleSpace: const AppBarGradient()),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(12),
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border)),
          child: const Row(children: [
            Icon(Icons.info_outline, size: 18, color: AppColors.primary),
            SizedBox(width: 10),
            Expanded(
                child: Text(
                    "Fill in the details below to register your complaint. An agent will be assigned and you'll be kept updated.",
                    style: TextStyle(color: AppColors.muted, fontSize: 12))),
          ]),
        ),
        SectionCard(
          icon: Icons.business,
          title: 'Account & Organisation',
          subtitle: 'Who is experiencing the issue?',
          children: [
            Row(children: const [
              Text('Organisation / Company', style: TextStyle(color: AppColors.muted, fontSize: 12.5)),
              SizedBox(width: 8),
              Pill('optional', AppColors.muted),
            ]),
            const SizedBox(height: 8),
            _dropdown<String>(
              value: orgValue,
              items: [
                const DropdownMenuItem(value: indiv, child: Text('Individual / Standard Subscriber')),
                const DropdownMenuItem(value: sme, child: Text('+ Small Business / SME')),
                for (final o in _orgs)
                  DropdownMenuItem(
                      value: o.id,
                      child: Text('${o.name} (${o.sla.labelWithHours})',
                          overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (v) => setState(() {
                _site = null;
                _sme = v == sme;
                _org = _orgs.where((o) => o.id == v).isEmpty
                    ? null
                    : _orgs.firstWhere((o) => o.id == v);
              }),
            ),
            if (_org != null) ...[
              _label('Site / Branch / Plant  (optional)'),
              _dropdown<String>(
                value: _site ?? '',
                items: [
                  const DropdownMenuItem(value: '', child: Text('Main / General Site')),
                  for (final s in _org!.sites) DropdownMenuItem(value: s, child: Text(s)),
                ],
                onChanged: (v) => setState(() => _site = (v == null || v.isEmpty) ? null : v),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: AppColors.tint(AppColors.primary, .08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.tint(AppColors.primary, .4))),
                child: Text(
                  '${_org!.name} · ${_org!.sla.labelWithHours} SLA\n'
                  'Contact: ${_org!.contactLine}\n'
                  'Resolution target: ${_org!.sla.hours}h'
                  '${TicketService.floorFor(_org!.sla) != Priority.low ? ' · Escalated to ${TicketService.floorFor(_org!.sla).label} priority' : ''}',
                  style: const TextStyle(color: AppColors.primary, fontSize: 11, height: 1.4),
                ),
              ),
            ],
          ],
        ),
        SectionCard(
          icon: Icons.warning_amber_rounded,
          title: 'Issue Details',
          subtitle: "Tell us what's wrong",
          children: [
            const Text('Complaint Category',
                style: TextStyle(color: AppColors.muted, fontSize: 12.5)),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final c in kCategories)
                GestureDetector(
                  onTap: () => setState(() => _category = c.id),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: _category == c.id
                          ? AppColors.tint(c.color, .16)
                          : AppColors.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: _category == c.id ? c.color : AppColors.border,
                          width: _category == c.id ? 1.5 : 1),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(c.icon, size: 15, color: c.color),
                      const SizedBox(width: 8),
                      Text(c.label,
                          style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: _category == c.id ? FontWeight.w700 : FontWeight.w400,
                              color: _category == c.id ? c.color : AppColors.text)),
                      if (_category == c.id) ...[
                        const SizedBox(width: 6),
                        Icon(Icons.check_circle, size: 14, color: c.color),
                      ],
                    ]),
                  ),
                ),
            ]),
            _label('Subject'),
            ZdField(
                controller: _subject,
                hint: 'e.g. Fiber link down / No internet service',
                icon: Icons.title),
            _label('Description'),
            ZdField(
                controller: _description,
                hint: 'Tell us what happened, when it started, and any steps you have already tried.',
                icon: Icons.notes,
                maxLines: 4),
          ],
        ),
        SectionCard(
          icon: Icons.tune,
          title: 'Location & Urgency',
          subtitle: 'Where and how critical is this?',
          children: [
            const Text('Location', style: TextStyle(color: AppColors.muted, fontSize: 12.5)),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: ZdField(
                    controller: _location,
                    hint: 'e.g. Lusaka CBD, Cairo Road / ...',
                    icon: Icons.place_outlined,
                    onChanged: (_) => setState(() {})),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 52,
                height: 52,
                child: OutlinedButton(
                  onPressed: _locating ? null : _locate,
                  style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      side: const BorderSide(color: AppColors.primary),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  child: _locating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary))
                      : const Icon(Icons.my_location, color: AppColors.primary),
                ),
              ),
            ]),
            if (_fix != null && _location.text.trim() == _fix!.label)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                      color: AppColors.tint(AppColors.primary, .1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.tint(AppColors.primary, .4))),
                  child: Text(
                      'GPS · ${_fix!.lat.toStringAsFixed(4)}, ${_fix!.lng.toStringAsFixed(4)} · ±${_fix!.accuracy.round()}m',
                      style: const TextStyle(color: AppColors.primary, fontSize: 10.5)),
                ),
              ),
            _label('How Urgent Is This?'),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 2.3,
              children: [
                for (final p in Priority.values)
                  GestureDetector(
                    onTap: () => setState(() => _priority = p),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: _priority == p
                            ? AppColors.tint(priorityColor(p), .12)
                            : AppColors.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: _priority == p ? priorityColor(p) : AppColors.border,
                            width: _priority == p ? 1.6 : 1),
                      ),
                      child: Row(children: [
                        Icon(
                            switch (p) {
                              Priority.low => Icons.arrow_downward,
                              Priority.medium => Icons.remove,
                              Priority.high => Icons.arrow_upward,
                              Priority.critical => Icons.warning_amber_rounded,
                            },
                            size: 16,
                            color: _priority == p ? priorityColor(p) : AppColors.muted),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(p.label,
                                    style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12.5,
                                        color: _priority == p
                                            ? priorityColor(p)
                                            : AppColors.text)),
                                Text(p.hint,
                                    style: const TextStyle(color: AppColors.muted, fontSize: 9.5)),
                              ]),
                        ),
                      ]),
                    ),
                  ),
              ],
            ),
          ],
        ),
        PrimaryButton(
          label: _submitting ? 'SUBMITTING...' : 'SUBMIT COMPLAINT',
          icon: Icons.send,
          onPressed: _submitting ? null : _submit,
        ),
        const SizedBox(height: 24),
      ]),
    );
  }
}
