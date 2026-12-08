import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../services/auth_service.dart';
import '../../widgets/common.dart';
import 'forgot_password_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;

  Future<void> _signIn() async {
    final e = _email.text.trim(), p = _password.text;
    if (e.isEmpty || p.isEmpty) {
      snack(context, 'Enter your email and password.', error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      await context.read<AuthService>().signIn(e, p);
    } catch (err) {
      if (mounted) snack(context, AuthService.friendlyError(err), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.75),
              radius: 1.1,
              colors: [Color(0xFF0E3B2A), Color(0xFF0A2521), AppColors.background],
              stops: [0, .45, 1],
            ),
          ),
          child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              child: Column(children: [
                const ZdLogo(),
                const SizedBox(height: 32),
                const Text('Welcome Back',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                const Text('Sign in to ZamtelDesk',
                    style: TextStyle(color: AppColors.muted, fontSize: 15)),
                const SizedBox(height: 6),
                const Text('Zamtel complaints & service tickets',
                    style: TextStyle(color: AppColors.teal, fontSize: 12, letterSpacing: .3)),
                const SizedBox(height: 40),
                ZdField(
                    controller: _email,
                    hint: 'Email address',
                    icon: Icons.mail_outline,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next),
                const SizedBox(height: 16),
                ZdField(
                    controller: _password,
                    hint: 'Password',
                    icon: Icons.lock_outline,
                    obscure: true,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _signIn()),
                const SizedBox(height: 22),
                PrimaryButton(label: 'SIGN IN', loading: _busy, onPressed: _signIn),
                const SizedBox(height: 22),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  TextButton(
                      onPressed: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const ForgotPasswordScreen())),
                      child: const Text('Forgot password?',
                          style: TextStyle(color: AppColors.primary))),
                  const Text('|', style: TextStyle(color: AppColors.muted)),
                  TextButton(
                      onPressed: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const RegisterScreen())),
                      child: const Text('Register',
                          style: TextStyle(color: AppColors.primary))),
                ]),
              ]),
            ),
          ),
        ),
        ),
      );
}
