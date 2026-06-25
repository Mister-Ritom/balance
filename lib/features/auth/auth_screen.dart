import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../state/providers.dart';
import '../../ui/theme/app_theme.dart';

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _loginEmail = TextEditingController();
  final _loginPassword = TextEditingController();
  bool _busy = false;

  Future<void> _login() async {
    setState(() => _busy = true);
    try {
      await ref
          .read(supabaseClientProvider)
          .auth
          .signInWithPassword(
            email: _loginEmail.text.trim(),
            password: _loginPassword.text,
          );

      // Post-login migration check
      final isGuest = ref.read(isGuestProvider);
      if (isGuest) {
        await ref.read(walletRepositoryProvider).migrateGuestData();
        await ref
            .read(sharedPreferencesProvider)
            .setBool('is_guest_mode', false);
        ref.read(isGuestProvider.notifier).state = false;
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Login failed: $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _google() async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Google login is coming soon (TODO)')),
    );
  }

  Future<void> _guest() async {
    setState(() => _busy = true);
    try {
      await ref.read(sharedPreferencesProvider).setBool('is_guest_mode', true);
      ref.read(isGuestProvider.notifier).state = true;
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Guest entry failed: $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sign In'), centerTitle: true),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: _LoginPanel(
              loginEmail: _loginEmail,
              loginPassword: _loginPassword,
              onLogin: _login,
              onGuest: _guest,
              onGoogle: _google,
              busy: _busy,
              onGoToSignUp: () {
                Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => const SignUpScreen()));
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _SignUpPanel extends StatelessWidget {
  const _SignUpPanel({
    required this.signUpEmail,
    required this.signUpPassword,
    required this.onCreateAccount,
    required this.onGoogle,
    required this.busy,
  });

  final TextEditingController signUpEmail;
  final TextEditingController signUpPassword;
  final VoidCallback onCreateAccount;
  final VoidCallback onGoogle;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 420,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Welcome to Your Wallet',
            style: Theme.of(context).textTheme.headlineLarge?.copyWith(
              fontSize: 48,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Experience the softest way to manage your digital assets.',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppTheme.onSurfaceVariant),
          ),
          const SizedBox(height: 24),
          _PillField(hint: 'Email', controller: signUpEmail),
          const SizedBox(height: 12),
          _PillField(
            hint: 'Password',
            obscure: true,
            controller: signUpPassword,
          ),
          const SizedBox(height: 16),
          _PrimaryButton(
            label: 'Create Account',
            onTap: onCreateAccount,
            busy: busy,
          ),
          const SizedBox(height: 14),
          _SecondaryButton(
            label: 'Continue with Google',
            onTap: onGoogle,
            icon: const Icon(Symbols.g_mobiledata, size: 26),
            busy: busy,
          ),
        ],
      ),
    );
  }
}

class _LoginPanel extends StatelessWidget {
  const _LoginPanel({
    required this.loginEmail,
    required this.loginPassword,
    required this.onLogin,
    required this.onGuest,
    required this.onGoogle,
    required this.onGoToSignUp,
    required this.busy,
  });

  final TextEditingController loginEmail;
  final TextEditingController loginPassword;
  final VoidCallback onLogin;
  final VoidCallback onGuest;
  final VoidCallback onGoogle;
  final VoidCallback onGoToSignUp;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 420,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Back to Balance',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            'Sign in to access your secure vault.',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppTheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          _PillField(hint: 'alex.rivera@ether.com', controller: loginEmail),
          const SizedBox(height: 12),
          _PillField(
            hint: '••••••••••••',
            obscure: true,
            controller: loginPassword,
          ),
          const SizedBox(height: 16),
          _PrimaryButton(
            label: 'Login',
            onTap: onLogin,
            trailing: const Icon(Symbols.arrow_forward, color: Colors.white),
            busy: busy,
          ),
          const SizedBox(height: 12),
          _SecondaryButton(
            label: 'Continue with Google',
            onTap: onGoogle,
            icon: const Icon(Symbols.g_mobiledata, size: 26),
            busy: busy,
          ),
          const SizedBox(height: 12),
          _SecondaryButton(
            label: 'Continue as Guest',
            onTap: onGuest,
            icon: const Icon(Symbols.person, size: 18),
            busy: busy,
          ),
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: busy ? null : onGoToSignUp,
              child: const Text('No account? Create one'),
            ),
          ),
        ],
      ),
    );
  }
}

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _signUpEmail = TextEditingController();
  final _signUpPassword = TextEditingController();
  bool _busy = false;

  Future<void> _createAccount() async {
    setState(() => _busy = true);
    try {
      await ref
          .read(supabaseClientProvider)
          .auth
          .signUp(
            email: _signUpEmail.text.trim(),
            password: _signUpPassword.text,
          );

      // Post-signup migration check
      final isGuest = ref.read(isGuestProvider);
      if (isGuest) {
        await ref.read(walletRepositoryProvider).migrateGuestData();
        await ref
            .read(sharedPreferencesProvider)
            .setBool('is_guest_mode', false);
        ref.read(isGuestProvider.notifier).state = false;
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Account created. Check email if confirmation is enabled.',
          ),
        ),
      );
      Navigator.of(context).maybePop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Sign up failed: $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _google() async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Google signup is coming soon (TODO)')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Account'), centerTitle: true),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                _SignUpPanel(
                  signUpEmail: _signUpEmail,
                  signUpPassword: _signUpPassword,
                  onCreateAccount: _createAccount,
                  onGoogle: _google,
                  busy: _busy,
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => Navigator.of(context).maybePop(),
                  child: const Text('Already have an account? Sign in'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PillField extends StatelessWidget {
  const _PillField({
    required this.hint,
    required this.controller,
    this.obscure = false,
  });
  final String hint;
  final TextEditingController controller;
  final bool obscure;
  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: AppTheme.surfaceContainerLowest,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 24,
          vertical: 18,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTheme.rFull),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({
    required this.label,
    required this.onTap,
    this.trailing,
    required this.busy,
  });
  final String label;
  final VoidCallback onTap;
  final Widget? trailing;
  final bool busy;
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: busy ? null : onTap,
      borderRadius: BorderRadius.circular(AppTheme.rFull),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: AppTheme.primary,
          borderRadius: BorderRadius.circular(AppTheme.rFull),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (busy)
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            else ...[
              Text(
                label,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 8), trailing!],
            ],
          ],
        ),
      ),
    );
  }
}

class _SecondaryButton extends StatelessWidget {
  const _SecondaryButton({
    required this.label,
    required this.onTap,
    required this.icon,
    required this.busy,
  });

  final String label;
  final VoidCallback onTap;
  final Widget icon;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: busy ? null : onTap,
      borderRadius: BorderRadius.circular(AppTheme.rFull),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        decoration: BoxDecoration(
          color: AppTheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AppTheme.rFull),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            icon,
            const SizedBox(width: 8),
            Text(
              label,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppTheme.onBackground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
