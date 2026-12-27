import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'core.dart';
import 'logic.dart';
import 'screens_main.dart';
import 'widgets.dart';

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Obx(() {
          final _ = langRx.value;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 24),
                  Center(
                    child: Container(
                      width: 84,
                      height: 84,
                      decoration: BoxDecoration(
                        color: primaryColor,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: const Icon(Icons.event_available,
                          color: Colors.white, size: 44),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Eventify',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold, color: primaryColor),
                  ),
                  Text(tr('Plan every event, easily'),
                      textAlign: TextAlign.center),
                  const SizedBox(height: 8),
                  Text(
                    tr('Local account only - your data stays on this device.'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 28),
                  Text(
                    mode == 0
                        ? tr('Welcome back')
                        : mode == 1
                            ? tr('Create your account')
                            : tr('Reset password'),
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  if (mode == 1)
                    formField(
                        controller: nameC,
                        label: tr('Full name'),
                        icon: Icons.person),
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
                          : (v) => (v == null || v.trim().isEmpty)
                              ? tr('This field is required')
                              : null,
                    ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: TextFormField(
                      controller: passC,
                      obscureText: !showPass,
                      decoration: InputDecoration(
                        labelText:
                            mode == 2 ? tr('New password') : tr('Password'),
                        prefixIcon: const Icon(Icons.lock),
                        suffixIcon: IconButton(
                          icon: Icon(showPass
                              ? Icons.visibility_off
                              : Icons.visibility),
                          onPressed: () => setState(() => showPass = !showPass),
                        ),
                      ),
                      validator: (v) => (v == null || v.length < 6)
                          ? tr('Password must be at least 6 characters')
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
                  FilledButton(
                    onPressed: submit,
                    child: Text(mode == 0
                        ? tr('Login')
                        : mode == 1
                            ? tr('Create account')
                            : tr('Reset password')),
                  ),
                  const SizedBox(height: 8),
                  if (mode == 0) ...[
                    TextButton(
                      onPressed: () => setState(() => mode = 2),
                      child: Text(tr('Forgot password?')),
                    ),
                    TextButton(
                      onPressed: () => setState(() => mode = 1),
                      child: Text(tr('No account? Register')),
                    ),
                  ] else
                    TextButton(
                      onPressed: () => setState(() => mode = 0),
                      child: Text(tr('Already have an account? Login')),
                    ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      TextButton(
                        onPressed: () => app.setLanguage('en'),
                        child: const Text('English'),
                      ),
                      const Text('|'),
                      TextButton(
                        onPressed: () => app.setLanguage('bn'),
                        child: const Text('বাংলা'),
                      ),
                    ],
                  ),
                  Text('${tr('Version')} $appVersion',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}
