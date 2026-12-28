import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'core.dart';
import 'logic.dart';
import 'screens_main.dart';
import 'widgets.dart';

/// Subtle fade + slide-up entrance for the auth form.
class LoginEntrance extends StatelessWidget {
  const LoginEntrance({super.key, required this.child, this.delayMs = 0});
  final Widget child;
  final int delayMs;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 550 + delayMs),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        final t = delayMs == 0
            ? value
            : ((value * (550 + delayMs) - delayMs) / 550).clamp(0.0, 1.0);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, 18 * (1 - t)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  // 0 login, 1 register, 2 forgot
  int mode = 0;
  final formKey = GlobalKey<FormState>();
  final nameC = TextEditingController();
  final emailC = TextEditingController();
  final phoneC = TextEditingController();
  final passC = TextEditingController();
  final confirmC = TextEditingController();
  bool showPass = false;

  @override
  void dispose() {
    nameC.dispose();
    emailC.dispose();
    phoneC.dispose();
    passC.dispose();
    confirmC.dispose();
    super.dispose();
  }

  void submit() {
    if (!formKey.currentState!.validate()) return;
    String? error;
    if (mode == 0) {
      error = app.login(emailC.text, passC.text);
    } else if (mode == 1) {
      error = app.register(nameC.text, emailC.text, phoneC.text, passC.text);
    } else {
      error = app.resetPassword(emailC.text, phoneC.text, passC.text);
      if (error == null) {
        snack('Password reset done. Please login.');
        setState(() => mode = 0);
        return;
      }
    }
    if (error != null) {
      snack(error);
      return;
    }
    app.refreshReminders();
    Get.offAll(() => const ShellScreen());
  }

  /// Language switch, text only, pinned to the top-right corner.
  Widget _languagePill(BuildContext context) {
    final isBn = langRx.value == 'bn';
    final scheme = Theme.of(context).colorScheme;
    Widget option(String code, String label, bool selected) {
      return InkWell(
        key: Key('login-language-$code'),
        borderRadius: BorderRadius.circular(999),
        onTap: () => app.setLanguage(code),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? primaryColor : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : scheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    return Container(
      key: const Key('login-language-pill'),
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [option('en', 'English', !isBn), option('bn', 'বাংলা', isBn)],
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    bool obscure = false,
    Widget? suffix,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        obscureText: obscure,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, size: 20),
          suffixIcon: suffix,
        ),
        validator:
            validator ??
            (v) => (v == null || v.trim().isEmpty)
                ? tr('This field is required')
                : null,
      ),
    );
  }

  Widget _passwordField({required String label}) {
    return _field(
      controller: passC,
      label: label,
      icon: Icons.lock_outline,
      obscure: !showPass,
      suffix: IconButton(
        icon: Icon(
          showPass ? Icons.visibility_off_outlined : Icons.visibility_outlined,
          size: 20,
        ),
        onPressed: () => setState(() => showPass = !showPass),
      ),
      validator: (v) => (v == null || v.length < 6)
          ? tr('Password must be at least 6 characters')
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Obx(() {
        final _ = langRx.value;
        return SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Language: top-right corner, text only.
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [_languagePill(context)],
                            ),
                            const SizedBox(height: 36),
                            LoginEntrance(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    'Eventify',
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.headlineLarge
                                        ?.copyWith(
                                          fontWeight: FontWeight.w800,
                                          color: primaryColor,
                                        ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    mode == 0
                                        ? tr('Welcome back')
                                        : mode == 1
                                        ? tr('Sign Up')
                                        : tr('Reset password'),
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    tr(
                                      'Login to continue planning your events',
                                    ),
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 28),
                            LoginEntrance(
                              delayMs: 120,
                              child: Form(
                                key: formKey,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    if (mode == 1)
                                      _field(
                                        controller: nameC,
                                        label: tr('Full name'),
                                        icon: Icons.person_outline,
                                      ),
                                    _field(
                                      controller: emailC,
                                      label: tr('Email'),
                                      icon: Icons.email_outlined,
                                      keyboardType: TextInputType.emailAddress,
                                      validator: (v) => isValidEmail(v ?? '')
                                          ? null
                                          : tr('Enter a valid email'),
                                    ),
                                    if (mode != 0)
                                      _field(
                                        controller: phoneC,
                                        label: tr('Phone'),
                                        icon: Icons.phone_outlined,
                                        keyboardType: TextInputType.phone,
                                        validator: mode == 1
                                            ? (_) => null
                                            : (v) =>
                                                  (v == null ||
                                                      v.trim().isEmpty)
                                                  ? tr('This field is required')
                                                  : null,
                                      ),
                                    _passwordField(
                                      label: mode == 2
                                          ? tr('New password')
                                          : tr('Password'),
                                    ),
                                    if (mode != 0)
                                      _field(
                                        controller: confirmC,
                                        label: tr('Confirm password'),
                                        icon: Icons.lock_outline,
                                        obscure: !showPass,
                                        validator: (v) => v == passC.text
                                            ? null
                                            : tr('Passwords do not match'),
                                      ),
                                    if (mode == 0)
                                      Align(
                                        alignment: Alignment.centerRight,
                                        child: TextButton(
                                          onPressed: () =>
                                              setState(() => mode = 2),
                                          child: Text(tr('Forgot password?')),
                                        ),
                                      ),
                                    const SizedBox(height: 8),
                                    FilledButton(
                                      onPressed: submit,
                                      child: Text(
                                        mode == 0
                                            ? tr('Login')
                                            : mode == 1
                                            ? tr('Create account')
                                            : tr('Reset password'),
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    if (mode == 0)
                                      Wrap(
                                        alignment: WrapAlignment.center,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          Text(tr("Don't have an account?")),
                                          TextButton(
                                            key: const Key(
                                              'auth-switch-signup',
                                            ),
                                            onPressed: () =>
                                                setState(() => mode = 1),
                                            child: Text(tr('Sign Up')),
                                          ),
                                        ],
                                      )
                                    else
                                      Center(
                                        child: TextButton(
                                          key: const Key('auth-switch-login'),
                                          onPressed: () =>
                                              setState(() => mode = 0),
                                          child: Text(
                                            tr(
                                              'Already have an account? Login',
                                            ),
                                            textAlign: TextAlign.center,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),
                            Text(
                              tr(
                                'Local account only - your data stays on this device.',
                              ),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${tr('Version')} $appVersion',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      }),
    );
  }
}
