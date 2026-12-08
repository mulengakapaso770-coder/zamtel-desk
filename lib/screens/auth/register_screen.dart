import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../services/auth_service.dart';
import '../../widgets/common.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _requestAgent = false;
  bool _busy = false;

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<AuthService>().register(
            fullName: _name.text,
            email: _email.text,
            phone: _phone.text,
            password: _password.text,
            requestAgent: _requestAgent,
          );
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } catch (e) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          backgroundColor: const Color(0xFFD32F2F),
          content: Text(AuthService.friendlyError(e)),
          action: SnackBarAction(
              label: 'SIGN IN',
              textColor: Colors.white,
              onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst)),
        ));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  String? _req(String? v, String m) => (v == null || v.trim().isEmpty) ? m : null;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            title: const Text('Create Account'), flexibleSpace: const AppBarGradient()),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _form,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Join ZamtelDesk',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              const Text('Register to log and track your Zamtel service complaints.',
                  style: TextStyle(color: AppColors.muted, fontSize: 13)),
              const SizedBox(height: 24),
              ZdField(
                  controller: _name,
                  hint: 'Full name',
                  icon: Icons.person_outline,
                  textInputAction: TextInputAction.next,
                  validator: (v) => _req(v, 'Enter your full name')),
              const SizedBox(height: 14),
              ZdField(
                  controller: _email,
                  hint: 'Email address',
                  icon: Icons.mail_outline,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  validator: (v) => (v == null || !v.contains('@') || !v.contains('.'))
                      ? 'Enter a valid email address'
                      : null),
              const SizedBox(height: 14),
              ZdField(
                  controller: _phone,
                  hint: 'Phone number (e.g. +260955000000)',
                  icon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  validator: (v) => (v == null || v.trim().length < 9)
                      ? 'Enter a valid phone number'
                      : null),
              const SizedBox(height: 14),
              ZdField(
                  controller: _password,
                  hint: 'Password',
                  icon: Icons.lock_outline,
                  obscure: true,
                  validator: (v) =>
                      (v == null || v.length < 6) ? 'At least 6 characters' : null),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.field,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: _requestAgent ? AppColors.amber : AppColors.border, width: 1.4),
                ),
                child: Row(children: [
                  const Icon(Icons.support_agent, color: AppColors.muted),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Request Agent Access',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      SizedBox(height: 2),
                      Text(
                          'A Zamtel admin will review and approve your request before you can manage tickets.',
                          style: TextStyle(color: AppColors.muted, fontSize: 11)),
                    ]),
                  ),
                  Switch(
                    value: _requestAgent,
                    activeThumbColor: AppColors.amber,
                    onChanged: (v) => setState(() => _requestAgent = v),
                  ),
                ]),
              ),
              if (_requestAgent) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.warnBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.tint(AppColors.amber, .5)),
                  ),
                  child: const Row(children: [
                    Icon(Icons.info_outline, size: 16, color: AppColors.amber),
                    SizedBox(width: 8),
                    Expanded(
                        child: Text(
                            'Your account will be created as a subscriber. You will see a waiting screen until an admin approves your agent request.',
                            style: TextStyle(color: AppColors.amber, fontSize: 11))),
                  ]),
                ),
              ],
              const SizedBox(height: 22),
              PrimaryButton(label: 'CREATE ACCOUNT', loading: _busy, onPressed: _submit),
              const SizedBox(height: 14),
              Center(
                child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Already have an account? Sign in',
                        style: TextStyle(color: AppColors.primary, fontSize: 12))),
              ),
            ]),
          ),
        ),
      );
}
