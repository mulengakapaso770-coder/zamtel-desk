import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/user_service.dart';
import '../../widgets/common.dart';
import '../../widgets/sync_status.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.user});
  final UserModel user;

  Color get _roleColor => switch (user.role) {
        UserRole.admin => AppColors.purple,
        UserRole.agent => AppColors.amber,
        UserRole.subscriber => AppColors.primary,
      };

  Future<void> _edit(BuildContext context) async {
    final name = TextEditingController(text: user.fullName.isEmpty ? user.email : user.fullName);
    final phone = TextEditingController(text: user.phoneNumber);
    final ok = await zdDialog<bool>(
      context,
      title: 'Edit Profile Details',
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        ZdField(controller: name, hint: 'Full Name', label: 'Full Name', icon: Icons.person_outline),
        const SizedBox(height: 12),
        ZdField(
            controller: phone,
            hint: 'Phone Number',
            label: 'Phone Number',
            icon: Icons.phone_outlined,
            keyboardType: TextInputType.phone),
      ]),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('CANCEL', style: TextStyle(color: AppColors.muted))),
        ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary, foregroundColor: Colors.black),
            child: const Text('SAVE', style: TextStyle(fontWeight: FontWeight.w800))),
      ],
    );
    if (ok == true && context.mounted) {
      await context
          .read<AuthService>()
          .updateProfile(user.uid, fullName: name.text, phone: phone.text);
    }
  }

  Future<void> _signOut(BuildContext context) async {
    final ok = await zdDialog<bool>(
      context,
      title: 'Sign out?',
      content: const Text('You will need to sign in again to view your tickets.',
          style: TextStyle(color: AppColors.muted, fontSize: 13)),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('CANCEL', style: TextStyle(color: AppColors.muted))),
        TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('SIGN OUT', style: TextStyle(color: AppColors.red))),
      ],
    );
    if (ok == true && context.mounted) {
      if (user.isStaff) {
        try {
          await context.read<UserService>().setDuty(user.uid, false);
        } catch (_) {}
      }
      await context.read<AuthService>().signOut();
    }
  }

  Widget _row(IconData i, String k, String v) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border)),
        child: Row(children: [
          Icon(i, color: AppColors.primary, size: 20),
          const SizedBox(width: 12),
          Text(k, style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
          const SizedBox(width: 12),
          Expanded(
              child: Text(v,
                  textAlign: TextAlign.right,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5))),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final initial = user.email.isEmpty ? '?' : user.email[0].toUpperCase();
    return ListView(padding: const EdgeInsets.all(16), children: [
      const SizedBox(height: 8),
      Center(
        child: Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.field,
              border: Border.all(color: AppColors.primary, width: 2)),
          alignment: Alignment.center,
          child: Text(initial,
              style: const TextStyle(
                  fontSize: 38, color: AppColors.primary, fontWeight: FontWeight.w600)),
        ),
      ),
      const SizedBox(height: 14),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Flexible(
            child: Text(user.email,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
        const SizedBox(width: 8),
        GestureDetector(
            onTap: () => _edit(context),
            child: const Icon(Icons.edit, size: 16, color: AppColors.primary)),
      ]),
      const SizedBox(height: 8),
      Center(child: Pill(user.role.label, _roleColor)),
      const SizedBox(height: 22),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        const Text('ACCOUNT DETAILS',
            style: TextStyle(color: AppColors.muted, fontSize: 10.5, letterSpacing: 1.2)),
        TextButton.icon(
            onPressed: () => _edit(context),
            icon: const Icon(Icons.edit, size: 13, color: AppColors.primary),
            label: const Text('Edit Details',
                style: TextStyle(color: AppColors.primary, fontSize: 12))),
      ]),
      _row(Icons.mail_outline, 'Email', user.email),
      _row(Icons.phone_outlined, 'Phone',
          user.phoneNumber.isEmpty ? 'Not set (Tap edit)' : user.phoneNumber),
      _row(Icons.calendar_today_outlined, 'Member since', fmtLong(user.createdAt)),
      const SizedBox(height: 10),
      const Text('FIREBASE SYNC',
          style: TextStyle(color: AppColors.muted, fontSize: 10.5, letterSpacing: 1.2)),
      const SizedBox(height: 8),
      FirebaseSyncCard(uid: user.uid, staff: user.isStaff),
      const SizedBox(height: 18),
      const Text('NOTIFICATIONS',
          style: TextStyle(color: AppColors.muted, fontSize: 10.5, letterSpacing: 1.2)),
      const SizedBox(height: 8),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border)),
        child: const Row(children: [
          Icon(Icons.notifications_active_outlined, color: AppColors.primary),
          SizedBox(width: 12),
          Expanded(
              child: Text(
                  'Push notifications are active on this device. In-app alerts update in real-time.',
                  style: TextStyle(color: AppColors.muted, fontSize: 12))),
        ]),
      ),
      const SizedBox(height: 22),
      OutlinedButton.icon(
        onPressed: () => _signOut(context),
        icon: const Icon(Icons.logout, color: AppColors.red, size: 18),
        label: const Text('SIGN OUT',
            style: TextStyle(color: AppColors.red, fontWeight: FontWeight.w800, letterSpacing: 1)),
        style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(50),
            side: const BorderSide(color: AppColors.red),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
      ),
      const SizedBox(height: 18),
      const Center(
          child: Text('$kAppVersion\n$kAppFooter',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, fontSize: 10.5))),
      const SizedBox(height: 16),
    ]);
  }
}
