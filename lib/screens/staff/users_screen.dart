import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../models/user_model.dart';
import '../../services/session_controller.dart';
import '../../services/user_service.dart';
import '../../widgets/common.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});
  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  String _q = '';
  final _search = TextEditingController();
  late final Stream<List<UserModel>> _users;

  @override
  void initState() {
    super.initState();
    _users = context.read<UserService>().watchAll();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Color _roleColor(UserRole r) => switch (r) {
        UserRole.admin => AppColors.purple,
        UserRole.agent => AppColors.amber,
        UserRole.subscriber => AppColors.muted,
      };

  Future<void> _changeRole(UserModel target) async {
    final picked = await showModalBottomSheet<UserRole>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Text('Change role — ${target.email}',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          ),
          for (final r in UserRole.values)
            ListTile(
              leading: Icon(
                  switch (r) {
                    UserRole.subscriber => Icons.person_outline,
                    UserRole.agent => Icons.headset_mic_outlined,
                    UserRole.admin => Icons.admin_panel_settings_outlined,
                  },
                  color: r == target.role ? AppColors.primary : AppColors.muted),
              title: Text(r.label,
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: r == target.role ? AppColors.primary : AppColors.text)),
              subtitle: Text(r.description,
                  style: const TextStyle(color: AppColors.muted, fontSize: 11)),
              trailing: r == target.role
                  ? const Icon(Icons.check_circle, color: AppColors.primary)
                  : null,
              onTap: () => Navigator.pop(context, r),
            ),
          const SizedBox(height: 8),
        ]),
      ),
    );
    if (picked != null && picked != target.role && mounted) {
      try {
        final me = context.read<SessionController>().user!;
        await context.read<UserService>().setRole(target.uid, picked, actorId: me.uid);
        if (mounted) snack(context, '${target.email} is now ${picked.label}.');
      } catch (e) {
        if (mounted) snack(context, 'Could not change role: $e', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = context.watch<SessionController>().user;
    return StreamBuilder<List<UserModel>>(
      stream: _users,
      builder: (context, snap) {
        final all = snap.data ?? const <UserModel>[];
        final q = _q.toLowerCase();
        final list = all
            .where((u) =>
                q.isEmpty ||
                u.email.toLowerCase().contains(q) ||
                u.fullName.toLowerCase().contains(q))
            .toList();
        return ListView(padding: const EdgeInsets.all(14), children: [
          ZdField(
              controller: _search,
              hint: 'Search by name or email...',
              icon: Icons.search,
              onChanged: (v) => setState(() => _q = v)),
          const SizedBox(height: 14),
          const Text('ACTIVE USERS',
              style: TextStyle(color: AppColors.primary, fontSize: 10.5, letterSpacing: 1.3)),
          const SizedBox(height: 8),
          for (final u in list)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: u.uid == me?.uid ? AppColors.primary : AppColors.border,
                    width: u.uid == me?.uid ? 1.4 : 1),
              ),
              child: Row(children: [
                CircleAvatar(
                    radius: 20,
                    backgroundColor: AppColors.field,
                    child: Text(u.email.isEmpty ? '?' : u.email[0].toUpperCase(),
                        style: const TextStyle(color: AppColors.primary))),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Flexible(
                          child: Text(u.uid == me?.uid ? '${u.email} (you)' : u.email,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13))),
                      const SizedBox(width: 6),
                      Pill(u.role.label, _roleColor(u.role), fill: u.role != UserRole.subscriber),
                    ]),
                    const SizedBox(height: 3),
                    Text(u.email,
                        style: const TextStyle(color: AppColors.muted, fontSize: 11)),
                    if (u.phoneNumber.isNotEmpty)
                      Text(u.phoneNumber,
                          style: const TextStyle(color: AppColors.muted, fontSize: 11)),
                    if (u.agentRequested && u.role == UserRole.subscriber)
                      const Padding(
                        padding: EdgeInsets.only(top: 4),
                        child: Text('Requested agent access',
                            style: TextStyle(color: AppColors.amber, fontSize: 10.5)),
                      ),
                  ]),
                ),
                if (u.uid != me?.uid)
                  IconButton(
                      onPressed: () => _changeRole(u),
                      icon: const Icon(Icons.manage_accounts, color: AppColors.primary)),
              ]),
            ),
        ]);
      },
    );
  }
}
