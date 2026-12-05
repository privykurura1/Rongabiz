import 'package:flutter/material.dart';

import '../app_state.dart';
import '../widgets/app_widgets.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key, required this.state});

  final AppState state;

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final formKey = GlobalKey<FormState>();
  final password = TextEditingController();
  bool loading = false;
  bool obscure = true;

  Future<void> save() async {
    if (!formKey.currentState!.validate()) return;
    setState(() => loading = true);
    try {
      await widget.state.firebase.changePassword(password.text);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not change password: $e')),
        );
      }
    }
    if (mounted) setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const AppHeaderCard(
                      eyebrow: 'SECURITY',
                      title: 'Create your own\npassword first.',
                      subtitle: 'Your owner created this account with a temporary password. Set a personal password before entering the workspace.',
                      icon: Icons.password_rounded,
                    ),
                    const SizedBox(height: 18),
                    AppFormSection(
                      title: 'Choose a secure password',
                      subtitle: 'Use at least 6 characters. This makes the account feel personal and more trustworthy to the worker.',
                      child: Form(
                        key: formKey,
                        child: Column(
                          children: [
                            TextFormField(
                              controller: password,
                              obscureText: obscure,
                              decoration: InputDecoration(
                                labelText: 'New password',
                                prefixIcon: const Icon(Icons.lock_outline_rounded),
                                suffixIcon: IconButton(
                                  onPressed: () => setState(() => obscure = !obscure),
                                  icon: Icon(
                                    obscure
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                ),
                              ),
                              validator: (value) =>
                                  (value ?? '').length < 6 ? 'Minimum 6 characters' : null,
                            ),
                            const SizedBox(height: 14),
                            const AppNotice(
                              title: 'Why this page matters',
                              message: 'A polished password setup step improves trust and makes the worker onboarding flow feel professionally designed.',
                              icon: Icons.shield_outlined,
                              color: BizColors.emerald,
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: loading ? null : save,
                                icon: loading
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(Icons.check_circle_outline_rounded),
                                label: const Text('Set password'),
                              ),
                            ),
                          ],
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
    );
  }
}
