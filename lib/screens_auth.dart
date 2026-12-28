import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'core.dart';
import 'logic.dart';
import 'screens_main.dart';
import 'widgets.dart';

/// Subtle fade + slide-up entrance for login header and form card.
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

  /// Language switch, pinned to the top-right of the login page.
  Widget _languagePill(BuildContext context) {
    final isBn = langRx.value == 'bn';
    Widget option(String code, String label, bool selected) {
      return InkWell(
        key: Key('login-language-$code'),
        borderRadius: BorderRadius.circular(999),
        onTap: () => app.setLanguage(code),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: selected ? primaryColor : Colors.white,
            ),
          ),
        ),
      );
    }

    return Container(
      key: const Key('login-language-pill'),
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [option('en', 'English', !isBn), option('bn', 'বাংলা', isBn)],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.62);
    return Scaffold(
      body: Obx(() {
        final _ = langRx.value;
        return Stack(
          children: [
            // Premium header band behind the brand + language pill.
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 300,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: dark
                        ? const [Color(0xFF3B2578), Color(0xFF1D1438)]
                        : const [Color(0xFF5B2BD6), Color(0xFF8B5CF6)],
                  ),
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(36),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: Form(
                      key: formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Language: top-right corner.
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [_languagePill(context)],
                          ),
                          const SizedBox(height: 34),
                          const LoginEntrance(
                            child: Text(
                              'Eventify',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          LoginEntrance(
                            delayMs: 120,
                            child: Text(
                              tr('Plan every event, easily'),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 15,
                                color: Colors.white.withValues(alpha: 0.88),
                              ),
                            ),
                          ),
                          const SizedBox(height: 30),
                          // Form card.
                          LoginEntrance(
                            delayMs: 220,
                            child: Container(
                              key: const Key('login-card'),
                              padding: const EdgeInsets.fromLTRB(
                                22,
                                24,
                                22,
                                18,
                              ),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.surface,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: dark
                                      ? const Color(0xFF332A52)
                                      : const Color(0xFFE7E3F5),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: primaryColor.withValues(
                                      alpha: dark ? 0.22 : 0.12,
                                    ),
                                    blurRadius: 30,
                                    offset: const Offset(0, 14),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    mode == 0
                                        ? tr('Welcome back')
                                        : mode == 1
                                        ? tr('Create your account')
                                        : tr('Reset password'),
                                    style: theme.textTheme.headlineSmall
                                        ?.copyWith(fontWeight: FontWeight.w800),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    mode == 0
                                        ? tr(
                                            'Login to continue planning your events',
                                          )
                                        : mode == 1
                                        ? tr(
                                            'Create an account to start planning',
                                          )
                                        : tr(
                                            'Set a new password for your account',
                                          ),
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: muted,
                                    ),
                                  ),
                                  const SizedBox(height: 22),
                                  if (mode == 1)
                                    formField(
                                      controller: nameC,
                                      label: tr('Full name'),
                                      icon: Icons.person,
                                    ),
                                  formField(
                                    controller: emailC,
                                    label: tr('Email'),
                                    icon: Icons.email,
                                    keyboardType: TextInputType.emailAddress,
                                    validator: (v) => isValidEmail(v ?? '')
                                        ? null
                                        : tr('Enter a valid email'),
                                  ),
                                  if (mode != 0)
                                    formField(
                                      controller: phoneC,
                                      label: tr('Phone'),
                                      icon: Icons.phone,
                                      keyboardType: TextInputType.phone,
                                      validator: mode == 1
                                          ? (_) => null
                                          : (v) =>
                                                (v == null || v.trim().isEmpty)
                                                ? tr('This field is required')
                                                : null,
                                    ),
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 14),
                                    child: TextFormField(
                                      controller: passC,
                                      obscureText: !showPass,
                                      decoration: InputDecoration(
                                        labelText: mode == 2
                                            ? tr('New password')
                                            : tr('Password'),
                                        prefixIcon: const Icon(Icons.lock),
                                        suffixIcon: IconButton(
                                          icon: Icon(
                                            showPass
                                                ? Icons.visibility_off
                                                : Icons.visibility,
                                          ),
                                          onPressed: () => setState(
                                            () => showPass = !showPass,
                                          ),
                                        ),
                                      ),
                                      validator: (v) =>
                                          (v == null || v.length < 6)
                                          ? tr(
                                              'Password must be at least 6 characters',
                                            )
                                          : null,
                                    ),
                                  ),
                                  if (mode != 0)
                                    formField(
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
                                  const SizedBox(height: 6),
                                  FilledButton(
                                    onPressed: submit,
                                    style: FilledButton.styleFrom(
                                      minimumSize: const Size.fromHeight(56),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      textStyle: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    child: Text(
                                      mode == 0
                                          ? tr('Login')
                                          : mode == 1
                                          ? tr('Create account')
                                          : tr('Reset password'),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  if (mode == 0)
                                    TextButton(
                                      onPressed: () => setState(() => mode = 1),
                                      child: Text(tr('No account? Register')),
                                    )
                                  else
                                    TextButton(
                                      onPressed: () => setState(() => mode = 0),
                                      child: Text(
                                        tr('Already have an account? Login'),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.lock_outline, size: 15, color: muted),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  tr(
                                    'Local account only - your data stays on this device.',
                                  ),
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: muted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            '${tr('Version')} $appVersion',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}
