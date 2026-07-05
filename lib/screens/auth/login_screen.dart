import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../providers/providers.dart';
import '../splash_screen.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs =
      TabController(length: 2, vsync: this, animationDuration: kTabScrollDuration);

  final _loginEmail = TextEditingController();
  final _loginPass = TextEditingController();
  final _signName = TextEditingController();
  final _signEmail = TextEditingController();
  final _signPass = TextEditingController();

  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _tabs.dispose();
    _loginEmail.dispose();
    _loginPass.dispose();
    _signName.dispose();
    _signEmail.dispose();
    _signPass.dispose();
    super.dispose();
  }

  Future<void> _wrap(Future<void> Function() fn) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await fn();
      if (!mounted) return;
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _bootstrapNext() async {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => const SplashScreen(),
      ),
    );
  }

  Future<void> _loginEmailPass() async {
    final auth = ref.read(authServiceProvider);
    await _wrap(() async {
      await auth.signInWithEmail(
        email: _loginEmail.text,
        password: _loginPass.text,
      );
      await _bootstrapNext();
    });
  }

  Future<void> _signUpEmailPass() async {
    final auth = ref.read(authServiceProvider);
    await _wrap(() async {
      await auth.signUpWithEmail(
        email: _signEmail.text,
        password: _signPass.text,
        displayName: _signName.text,
      );
      await _bootstrapNext();
    });
  }

  Future<void> _google() async {
    final auth = ref.read(authServiceProvider);
    await _wrap(() async {
      final cred = await auth.signInWithGoogle();
      if (cred?.user != null) {
        await _bootstrapNext();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 28),
              const Text(
                'SoundWave',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 38,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1.2,
                  color: AppColors.accent,
                ),
              ),
              Text(
                'Listen without limits.',
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 36),
              TabBar(
                controller: _tabs,
                indicatorColor: AppColors.accent,
                labelStyle:
                    const TextStyle(fontWeight: FontWeight.bold, letterSpacing: .2),
                tabs: const [
                  Tab(text: 'Sign In'),
                  Tab(text: 'Create account'),
                ],
              ),
              const SizedBox(height: 24),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    _error!,
                    style: TextStyle(color: Colors.redAccent.shade200),
                  ),
                ),
              Expanded(
                child: TabBarView(
                  controller: _tabs,
                  children: [
                    _credentialsForm(
                      onSubmitLabel: 'Sign in',
                      onSubmit: _loginEmailPass,
                      controls: Column(
                        children: [
                          TextField(
                            controller: _loginEmail,
                            decoration: const InputDecoration(
                              labelText: 'Email',
                              prefixIcon: Icon(Icons.mail_outline),
                            ),
                            keyboardType: TextInputType.emailAddress,
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: _loginPass,
                            decoration: const InputDecoration(
                              labelText: 'Password',
                              prefixIcon: Icon(Icons.lock_outline),
                            ),
                            obscureText: true,
                          ),
                        ],
                      ),
                    ),
                    _credentialsForm(
                      onSubmitLabel: 'Continue',
                      onSubmit: _signUpEmailPass,
                      controls: Column(
                        children: [
                          TextField(
                            controller: _signName,
                            decoration: const InputDecoration(
                              labelText: 'Display name',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: _signEmail,
                            decoration: const InputDecoration(
                              labelText: 'Email',
                              prefixIcon: Icon(Icons.mail_outline),
                            ),
                            keyboardType: TextInputType.emailAddress,
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: _signPass,
                            decoration: const InputDecoration(
                              labelText: 'Password',
                              prefixIcon: Icon(Icons.lock_outline),
                            ),
                            obscureText: true,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textPrimary,
                  minimumSize: const Size.fromHeight(52),
                  side: BorderSide(color: Colors.white.withValues(alpha: .16)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _busy ? null : _google,
                icon: Image.network(
                  'https://developers.google.com/identity/images/g-logo.png',
                  width: 20,
                  height: 20,
                  errorBuilder: (_, __, ___) =>
                      const Icon(Icons.g_translate, color: Colors.white70),
                ),
                label: const Text('Continue with Google'),
              ),
              const SizedBox(height: 16),
              Text(
                'By continuing you acknowledge this is not affiliated with Spotify Inc.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary.withValues(alpha: .8),
                      height: 1.35,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _credentialsForm({
    required String onSubmitLabel,
    required VoidCallback onSubmit,
    required Widget controls,
  }) {
    return ListView(
      children: [
        controls,
        const SizedBox(height: 26),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.accent,
            foregroundColor: Colors.black,
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: _busy ? null : onSubmit,
          child: _busy
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(onSubmitLabel, style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
      ],
    );
  }
}
