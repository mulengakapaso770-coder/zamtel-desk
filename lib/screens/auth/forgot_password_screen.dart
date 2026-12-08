import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../services/auth_service.dart';
import '../../widgets/common.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});
  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _email = TextEditingController();
  bool _busy = false;
  bool _sent = false;

  Future<void> _send() async {
    if (_email.text.trim().isEmpty) {
      snack(context, 'Enter your email address.', error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      await context.read<AuthService>().sendPasswordReset(_email.text);
      if (mounted) setState(() => _sent = true);
    } catch (e) {
      if (mounted) snack(context, AuthService.friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Widget _badge(IconData i) => Container(
        width: 96,
        height: 96,
        decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.field,
            border: Border.all(color: AppColors.primary, width: 2)),
        child: Icon(i, size: 42, color: AppColors.primary),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            title: const Text('Reset Password'), flexibleSpace: const AppBarGradient()),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: _sent
              ? Column(children: [
                  const SizedBox(height: 40),
                  _badge(Icons.mark_email_read_outlined),
                  const SizedBox(height: 24),
                  const Text('Check your inbox',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  Text(
                      'A password reset link has been sent to ${_email.text.trim()}.\nFollow the link to set a new password.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
                  const SizedBox(height: 30),
                  PrimaryButton(
                      label: 'BACK TO SIGN IN', onPressed: () => Navigator.pop(context)),
                ])
              : Column(children: [
                  const SizedBox(height: 30),
                  _badge(Icons.lock_reset),
                  const SizedBox(height: 24),
                  const Text('Forgot your password?',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  const Text(
                      "Enter the email address linked to your account and we'll send you a reset link.",
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.muted, fontSize: 12.5)),
                  const SizedBox(height: 28),
                  ZdField(
                      controller: _email,
                      hint: 'Email address',
                      icon: Icons.mail_outline,
                      keyboardType: TextInputType.emailAddress,
                      onSubmitted: (_) => _send()),
                  const SizedBox(height: 18),
                  PrimaryButton(label: 'SEND RESET LINK', loading: _busy, onPressed: _send),
                ]),
        ),
      );
}
