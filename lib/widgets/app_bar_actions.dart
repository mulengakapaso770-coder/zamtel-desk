import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../models/ticket_model.dart';
import '../models/user_model.dart';
import '../screens/shared/notifications_screen.dart';
import '../services/notification_service.dart';
import '../services/session_controller.dart';

class BellButton extends StatefulWidget {
  const BellButton({super.key, required this.user});
  final UserModel user;
  @override
  State<BellButton> createState() => _BellButtonState();
}

class _BellButtonState extends State<BellButton> {
  // Subscribed once, not on every app-bar rebuild.
  late final Stream<List<NotificationModel>> _stream =
      context.read<NotificationService>().watch(widget.user);

  @override
  Widget build(BuildContext context) => StreamBuilder<List<NotificationModel>>(
        stream: _stream,
        builder: (context, snap) {
          final uid = widget.user.uid;
          final unread = (snap.data ?? const []).where((n) => !n.isReadBy(uid)).length;
          return IconButton(
            tooltip: 'Notifications',
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => NotificationsScreen(user: widget.user))),
            icon: Badge(
              isLabelVisible: unread > 0,
              backgroundColor: AppColors.red,
              label: Text(unread > 99 ? '99+' : '$unread'),
              child: Icon(unread > 0 ? Icons.notifications_active : Icons.notifications_none),
            ),
          );
        },
      );
}

/// "OFF DUTY / ON DUTY" pill in the staff app bar.
class DutyChip extends StatelessWidget {
  const DutyChip({super.key});
  @override
  Widget build(BuildContext context) {
    final duty = context.watch<DutyController>();
    final on = duty.onDuty;
    return GestureDetector(
      onTap: duty.busy
          ? null
          : () async {
              final err = await duty.toggle();
              if (err != null && context.mounted) {
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(SnackBar(
                      backgroundColor: const Color(0xFFD32F2F), content: Text(err)));
              }
            },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: on ? Colors.white : AppColors.background,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: on ? Colors.white : Colors.white70),
        ),
        child: duty.busy
            ? const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary))
            : Row(mainAxisSize: MainAxisSize.min, children: [
                Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: on ? AppColors.primary : AppColors.amber)),
                const SizedBox(width: 6),
                Text(on ? 'ON DUTY' : 'OFF DUTY',
                    style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: on ? AppColors.appBar : Colors.white)),
              ]),
      ),
    );
  }
}
