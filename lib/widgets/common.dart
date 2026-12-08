import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/ticket_model.dart';

class ZdLogo extends StatelessWidget {
  const ZdLogo({super.key, this.size = 150});
  final double size;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * .03),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: AppGradients.brand,
          boxShadow: [
            BoxShadow(
                color: AppColors.tint(AppColors.primary, .35),
                blurRadius: size * .25,
                spreadRadius: size * .02),
          ],
        ),
        child: Container(
          decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.field),
          alignment: Alignment.center,
          child: ShaderMask(
            shaderCallback: (r) => AppGradients.brand.createShader(r),
            child: Text('ZD',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: size * 0.33,
                    fontWeight: FontWeight.w900)),
          ),
        ),
      );
}

class ZdField extends StatefulWidget {
  const ZdField({
    super.key,
    required this.controller,
    required this.hint,
    this.icon,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction,
    this.validator,
    this.maxLines = 1,
    this.onChanged,
    this.onSubmitted,
    this.suffix,
    this.label,
    this.readOnly = false,
  });
  final TextEditingController controller;
  final String hint;
  final String? label;
  final IconData? icon;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final String? Function(String?)? validator;
  final int maxLines;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final Widget? suffix;
  final bool readOnly;
  @override
  State<ZdField> createState() => _ZdFieldState();
}

class _ZdFieldState extends State<ZdField> {
  late bool _hide = widget.obscure;
  OutlineInputBorder _b(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: c, width: w));

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: widget.controller,
        obscureText: _hide,
        keyboardType: widget.keyboardType,
        textInputAction: widget.textInputAction,
        validator: widget.validator,
        maxLines: widget.obscure ? 1 : widget.maxLines,
        minLines: widget.maxLines > 1 ? widget.maxLines : null,
        onChanged: widget.onChanged,
        onFieldSubmitted: widget.onSubmitted,
        readOnly: widget.readOnly,
        style: const TextStyle(color: AppColors.text, fontSize: 15),
        decoration: InputDecoration(
          filled: true,
          fillColor: AppColors.field,
          hintText: widget.hint,
          labelText: widget.label,
          hintStyle: const TextStyle(color: AppColors.muted, fontSize: 14),
          labelStyle: const TextStyle(color: AppColors.muted),
          prefixIcon: widget.icon == null
              ? null
              : Icon(widget.icon, color: AppColors.primary, size: 22),
          suffixIcon: widget.obscure
              ? IconButton(
                  icon: Icon(
                      _hide ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                      color: AppColors.muted),
                  onPressed: () => setState(() => _hide = !_hide))
              : widget.suffix,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          enabledBorder: _b(AppColors.border),
          focusedBorder: _b(AppColors.primary, 1.6),
          errorBorder: _b(AppColors.red),
          focusedErrorBorder: _b(AppColors.red, 1.6),
          border: _b(AppColors.border),
        ),
      );
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton(
      {super.key, required this.label, required this.onPressed, this.loading = false, this.icon});
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Container(
        height: 52,
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: (loading || onPressed == null) ? null : AppGradients.brand,
          color: (loading || onPressed == null) ? const Color(0xFF2B3A33) : null,
          borderRadius: BorderRadius.circular(12),
          boxShadow: (loading || onPressed == null)
              ? null
              : [BoxShadow(color: AppColors.tint(AppColors.primary, .35), blurRadius: 14, offset: const Offset(0, 5))],
        ),
        child: ElevatedButton(
          onPressed: loading ? null : onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            foregroundColor: Colors.black,
            disabledBackgroundColor: Colors.transparent,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: loading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.muted))
              : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 8)],
                  Text(label,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, letterSpacing: 1.1, fontSize: 14)),
                ]),
        ),
      );
}

class SectionCard extends StatelessWidget {
  const SectionCard(
      {super.key, required this.icon, required this.title, this.subtitle, required this.children});
  final IconData icon;
  final String title;
  final String? subtitle;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                    color: AppColors.tint(AppColors.primary, .15),
                    borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: 12),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                if (subtitle != null)
                  Text(subtitle!,
                      style: const TextStyle(color: AppColors.muted, fontSize: 11.5)),
              ]),
            ]),
          ),
          const Divider(height: 1, color: AppColors.border),
          Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children)),
        ]),
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, required this.message});
  final IconData icon;
  final String title;
  final String message;
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.field,
                  border: Border.all(color: AppColors.border)),
              child: Icon(icon, size: 38, color: AppColors.primary),
            ),
            const SizedBox(height: 18),
            Text(title,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 6),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
          ]),
        ),
      );
}

class Pill extends StatelessWidget {
  const Pill(this.text, this.color, {super.key, this.fill = false});
  final String text;
  final Color color;
  final bool fill;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(
          color: fill ? AppColors.tint(color, .18) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color, width: 1.2),
        ),
        child: Text(text,
            style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700)),
      );
}

Color statusColor(TicketStatus s) => switch (s) {
      TicketStatus.received => AppColors.blue,
      TicketStatus.inProgress => AppColors.amber,
      TicketStatus.escalated => AppColors.red,
      TicketStatus.resolved => AppColors.cyan,
      TicketStatus.closed => AppColors.primary,
    };

IconData statusIcon(TicketStatus s) => switch (s) {
      TicketStatus.received => Icons.inbox_rounded,
      TicketStatus.inProgress => Icons.autorenew_rounded,
      TicketStatus.escalated => Icons.priority_high_rounded,
      TicketStatus.resolved => Icons.task_alt_rounded,
      TicketStatus.closed => Icons.check_circle_rounded,
    };

Color priorityColor(Priority p) => switch (p) {
      Priority.low => AppColors.cyan,
      Priority.medium => AppColors.blue,
      Priority.high => AppColors.amber,
      Priority.critical => AppColors.red,
    };

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});
  final TicketStatus status;
  @override
  Widget build(BuildContext context) {
    final c = statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.tint(c, .16),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c, width: 1.2),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(statusIcon(status), size: 12, color: c),
        const SizedBox(width: 4),
        Text(status.label,
            style: TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

/// Rounded, colour-tinted icon tile (categories, notification kinds...).
class IconTile extends StatelessWidget {
  const IconTile(this.icon, this.color, {super.key, this.size = 36});
  final IconData icon;
  final Color color;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: AppGradients.soft(color),
          borderRadius: BorderRadius.circular(size * .3),
          border: Border.all(color: AppColors.tint(color, .45)),
        ),
        child: Icon(icon, color: color, size: size * .55),
      );
}

class PriorityChip extends StatelessWidget {
  const PriorityChip(this.priority, {super.key});
  final Priority priority;
  @override
  Widget build(BuildContext context) =>
      Pill(priority.label, priorityColor(priority), fill: true);
}

/// Shown on open tickets that have passed their SLA resolution target.
class OverduePill extends StatelessWidget {
  const OverduePill({super.key});
  @override
  Widget build(BuildContext context) => const Pill('Overdue', AppColors.red, fill: true);
}

/// Shown while a ticket has local changes waiting to upload (offline).
class PendingSyncPill extends StatelessWidget {
  const PendingSyncPill({super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.muted, width: 1.2),
        ),
        child: const Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.cloud_upload_outlined, size: 12, color: AppColors.muted),
          SizedBox(width: 4),
          Text('Pending sync',
              style: TextStyle(color: AppColors.muted, fontSize: 11, fontWeight: FontWeight.w700)),
        ]),
      );
}

/// Standard dark dialog used across the app.
Future<T?> zdDialog<T>(BuildContext context,
    {required String title, required Widget content, required List<Widget> actions}) {
  return showDialog<T>(
    context: context,
    builder: (_) => AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
      content: content,
      actions: actions,
    ),
  );
}

void snack(BuildContext context, String msg, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(color: Colors.white)),
      backgroundColor: error ? const Color(0xFFD32F2F) : AppColors.appBar,
    ));
}
