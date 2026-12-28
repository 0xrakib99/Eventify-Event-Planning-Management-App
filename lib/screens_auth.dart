import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'core.dart';
import 'logic.dart';
import 'screens_main.dart';
import 'widgets.dart';

/// Subtle fade + slide-up entrance for the auth card.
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

/// Black card with the red diagonal panel on the right (reference design).
class AuthDiagonalPainter extends CustomPainter {
  const AuthDiagonalPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final black = Paint()..color = const Color(0xFF10121C);
    canvas.drawRect(Offset.zero & size, black);
    final red = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF8F2418), Color(0xFFC93A24), Color(0xFFE4572E)],
      ).createShader(Offset.zero & size);
    final path = Path()
      ..moveTo(size.width * 0.38, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width * 0.70, size.height)
      ..close();
    canvas.drawPath(path, red);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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

  static const _red = Color(0xFFD6452B);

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
  Widget _languagePill() {
    final isBn = langRx.value == 'bn';
    Widget option(String code, String label, bool selected) {
      return InkWell(
        key: Key('login-language-$code'),
        borderRadius: BorderRadius.circular(999),
        onTap: () => app.setLanguage(code),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: selected ? const Color(0xFF8F2418) : Colors.white,
            ),
          ),
        ),
      );
    }

    return Container(
      key: const Key('login-language-pill'),
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [option('en', 'English', !isBn), option('bn', 'বাংলা', isBn)],
      ),
    );
  }

  /// Underline field like the reference: label above, icon at the right end.
  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    bool obscure = false,
    Widget? suffix,
    String? Function(String?)? validator,
  }) {
    const line = Color(0xFF9AA0AE);
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 13, color: Color(0xFFD7DAE2)),
          ),
          TextFormField(
            controller: controller,
            keyboardType: keyboardType,
            obscureText: obscure,
            style: const TextStyle(color: Colors.white, fontSize: 15),
            cursorColor: _red,
            decoration: InputDecoration(
              isDense: true,
              filled: false,
              contentPadding: const EdgeInsets.only(top: 8, bottom: 8),
              suffixIcon:
                  suffix ??
                  Icon(icon, size: 18, color: const Color(0xFF8A8F9C)),
              suffixIconConstraints: const BoxConstraints(
                minWidth: 32,
                minHeight: 32,
              ),
              enabledBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: line),
              ),
              focusedBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: _red, width: 1.6),
              ),
              errorBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: Color(0xFFFF7A66)),
              ),
              focusedErrorBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: Color(0xFFFF7A66), width: 1.6),
              ),
              errorStyle: const TextStyle(color: Color(0xFFFF9A86)),
            ),
            validator:
                validator ??
                (v) => (v == null || v.trim().isEmpty)
                    ? tr('This field is required')
                    : null,
          ),
        ],
      ),
    );
  }

  Widget _passwordField({required String label}) {
    return _field(
      controller: passC,
      label: label,
      icon: Icons.lock,
      obscure: !showPass,
      suffix: IconButton(
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
        icon: Icon(
          showPass ? Icons.lock_open : Icons.lock,
          size: 18,
          color: const Color(0xFF8A8F9C),
        ),
        onPressed: () => setState(() => showPass = !showPass),
      ),
      validator: (v) => (v == null || v.length < 6)
          ? tr('Password must be at least 6 characters')
          : null,
    );
  }

  Widget _redButton(String label) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF9E2A1A), Color(0xFFE4572E)],
        ),
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: _red.withValues(alpha: 0.45),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: FilledButton(
        onPressed: submit,
        style: FilledButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        child: Text(label),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0C12),
      body: Obx(() {
        final _ = langRx.value;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Language: top-right corner, text only.
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [_languagePill()],
                    ),
                    const SizedBox(height: 14),
                    LoginEntrance(
                      child: Container(
                        key: const Key('login-card'),
                        decoration: BoxDecoration(
                          border: Border.all(color: _red, width: 1.4),
                          boxShadow: [
                            BoxShadow(
                              color: _red.withValues(alpha: 0.35),
                              blurRadius: 28,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: ClipRect(
                          child: CustomPaint(
                            key: const Key('auth-diagonal'),
                            painter: const AuthDiagonalPainter(),
                            child: Form(
                              key: formKey,
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  22,
                                  26,
                                  18,
                                  24,
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Form on the black side.
                                    Expanded(
                                      flex: 13,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          Text(
                                            mode == 0
                                                ? tr('Login')
                                                : mode == 1
                                                ? tr('Sign Up')
                                                : tr('Reset password'),
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(
                                              fontSize: 28,
                                              fontWeight: FontWeight.w800,
                                              color: Colors.white,
                                            ),
                                          ),
                                          const SizedBox(height: 26),
                                          if (mode == 1)
                                            _field(
                                              controller: nameC,
                                              label: tr('Full name'),
                                              icon: Icons.person,
                                            ),
                                          _field(
                                            controller: emailC,
                                            label: tr('Email'),
                                            icon: Icons.person,
                                            keyboardType:
                                                TextInputType.emailAddress,
                                            validator: (v) =>
                                                isValidEmail(v ?? '')
                                                ? null
                                                : tr('Enter a valid email'),
                                          ),
                                          if (mode != 0)
                                            _field(
                                              controller: phoneC,
                                              label: tr('Phone'),
                                              icon: Icons.phone,
                                              keyboardType: TextInputType.phone,
                                              validator: mode == 1
                                                  ? (_) => null
                                                  : (v) =>
                                                        (v == null ||
                                                            v.trim().isEmpty)
                                                        ? tr(
                                                            'This field is required',
                                                          )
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
                                                  : tr(
                                                      'Passwords do not match',
                                                    ),
                                            ),
                                          if (mode == 0)
                                            Align(
                                              alignment: Alignment.centerRight,
                                              child: TextButton(
                                                onPressed: () =>
                                                    setState(() => mode = 2),
                                                style: TextButton.styleFrom(
                                                  foregroundColor: const Color(
                                                    0xFFC9CDD6,
                                                  ),
                                                  padding: EdgeInsets.zero,
                                                  minimumSize: const Size(
                                                    0,
                                                    32,
                                                  ),
                                                ),
                                                child: Text(
                                                  tr('Forgot password?'),
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          const SizedBox(height: 8),
                                          _redButton(
                                            mode == 0
                                                ? tr('Login')
                                                : mode == 1
                                                ? tr('Create account')
                                                : tr('Reset password'),
                                          ),
                                          const SizedBox(height: 18),
                                          if (mode == 0) ...[
                                            Text(
                                              tr("Don't have an account?"),
                                              textAlign: TextAlign.center,
                                              style: const TextStyle(
                                                fontSize: 13,
                                                color: Color(0xFFD7DAE2),
                                              ),
                                            ),
                                            Center(
                                              child: TextButton(
                                                key: const Key(
                                                  'auth-switch-signup',
                                                ),
                                                onPressed: () =>
                                                    setState(() => mode = 1),
                                                style: TextButton.styleFrom(
                                                  foregroundColor: _red,
                                                  padding: EdgeInsets.zero,
                                                  minimumSize: const Size(
                                                    0,
                                                    32,
                                                  ),
                                                ),
                                                child: Text(
                                                  tr('Sign Up'),
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ] else
                                            Center(
                                              child: TextButton(
                                                key: const Key(
                                                  'auth-switch-login',
                                                ),
                                                onPressed: () =>
                                                    setState(() => mode = 0),
                                                style: TextButton.styleFrom(
                                                  foregroundColor: Colors.white,
                                                ),
                                                child: Text(
                                                  tr(
                                                    'Already have an account? Login',
                                                  ),
                                                  textAlign: TextAlign.center,
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    // Welcome text on the red diagonal.
                                    Expanded(
                                      flex: 7,
                                      child: LoginEntrance(
                                        delayMs: 160,
                                        child: Padding(
                                          padding: const EdgeInsets.only(
                                            top: 44,
                                          ),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.end,
                                            children: [
                                              Text(
                                                mode == 0
                                                    ? tr('WELCOME BACK!')
                                                    : tr('WELCOME!'),
                                                textAlign: TextAlign.right,
                                                style: const TextStyle(
                                                  fontSize: 24,
                                                  height: 1.15,
                                                  fontWeight: FontWeight.w900,
                                                  color: Colors.white,
                                                ),
                                              ),
                                              const SizedBox(height: 12),
                                              Text(
                                                mode == 0
                                                    ? tr(
                                                        'We are happy to have you with us again. If you need anything, we are here to help.',
                                                      )
                                                    : tr(
                                                        'Create your account and start planning your events with us.',
                                                      ),
                                                textAlign: TextAlign.right,
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  height: 1.45,
                                                  color: Colors.white
                                                      .withValues(alpha: 0.92),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      tr(
                        'Local account only - your data stays on this device.',
                      ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF9AA0AE),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${tr('Version')} $appVersion',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF9AA0AE),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
