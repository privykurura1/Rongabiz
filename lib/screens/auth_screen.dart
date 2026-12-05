import 'package:flutter/material.dart';

import '../app_state.dart';
import '../widgets/app_widgets.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.state});

  final AppState state;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool ownerMode = false;
  bool loading = false;
  bool obscure = true;

  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final formKey = GlobalKey<FormState>();

  Future<void> submit() async {
    if (!formKey.currentState!.validate()) return;

    setState(() => loading = true);
    try {
      if (ownerMode) {
        await widget.state.firebase.registerOwner(
          name: name.text,
          email: email.text,
          password: password.text,
        );
      } else {
        await widget.state.firebase.signIn(
          email: email.text,
          password: password.text,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_friendlyError(e.toString()))),
        );
      }
    }
    if (mounted) setState(() => loading = false);
  }

  String _friendlyError(String value) {
    if (value.contains('invalid-credential')) {
      return 'Email or password is incorrect.';
    }
    if (value.contains('email-already-in-use')) {
      return 'An account already exists for this email.';
    }
    if (value.contains('weak-password')) {
      return 'Use a stronger password with at least 6 characters.';
    }
    return value;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  children: [
                    const AppHeaderCard(
                      eyebrow: 'RONGABIZ',
                      title: 'Run your business\nWithout messy tools.',
                      subtitle: 'A cleaner, more believable interface for owners and workers — designed to feel like a real product, not an AI mockup.',
                      icon: Icons.dashboard_customize_outlined,
                    ),
                    const SizedBox(height: 18),
                    AppCard(
                      padding: const EdgeInsets.all(22),
                      child: Form(
                        key: formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                const BrandMark(size: 52),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'RongaBiz',
                                        style: TextStyle(
                                          color: BizColors.navy,
                                          fontSize: 24,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: -.9,
                                        ),
                                      ),
                                      Text(
                                        ownerMode
                                            ? 'Create the owner account'
                                            : 'Secure sign in for owners and workers',
                                        style: const TextStyle(
                                          color: BizColors.muted,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            SegmentedButton<bool>(
                              segments: const [
                                ButtonSegment(
                                  value: false,
                                  label: Text('Sign in'),
                                  icon: Icon(Icons.login_rounded),
                                ),
                                ButtonSegment(
                                  value: true,
                                  label: Text('Owner signup'),
                                  icon: Icon(Icons.business_center_outlined),
                                ),
                              ],
                              selected: {ownerMode},
                              onSelectionChanged: (value) {
                                setState(() => ownerMode = value.first);
                              },
                            ),
                            const SizedBox(height: 20),
                            if (ownerMode) ...[
                              TextFormField(
                                controller: name,
                                textCapitalization: TextCapitalization.words,
                                decoration: const InputDecoration(
                                  labelText: 'Owner name',
                                  prefixIcon: Icon(Icons.person_outline_rounded),
                                ),
                                validator: (value) =>
                                    (value ?? '').trim().isEmpty ? 'Enter your name' : null,
                              ),
                              const SizedBox(height: 12),
                            ],
                            TextFormField(
                              controller: email,
                              keyboardType: TextInputType.emailAddress,
                              decoration: InputDecoration(
                                labelText: ownerMode ? 'Owner email' : 'Email',
                                prefixIcon: const Icon(Icons.email_outlined),
                              ),
                              validator: (value) {
                                final text = (value ?? '').trim();
                                return !text.contains('@') ? 'Enter a valid email' : null;
                              },
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: password,
                              obscureText: obscure,
                              decoration: InputDecoration(
                                labelText: 'Password',
                                prefixIcon: const Icon(Icons.lock_outline),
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
                            const SizedBox(height: 16),
                            AppNotice(
                              title: ownerMode ? 'Owner flow' : 'Worker flow',
                              message: ownerMode
                                  ? 'After signup you will create the business, shops and worker rights such as sell-only, stock-only or full manager access.'
                                  : 'Workers use the login created by the owner and only see the shops and actions granted to them.',
                              icon: ownerMode ? Icons.admin_panel_settings_outlined : Icons.manage_accounts_outlined,
                              color: ownerMode ? BizColors.emerald : BizColors.blue,
                            ),
                            const SizedBox(height: 18),
                            FilledButton.icon(
                              onPressed: loading ? null : submit,
                              icon: loading
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Icon(ownerMode ? Icons.rocket_launch_outlined : Icons.login_rounded),
                              label: Text(ownerMode ? 'Create owner account' : 'Sign in'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.shield_outlined, size: 15, color: BizColors.muted),
                        SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Worker access is restricted by shop assignment and role-based rights.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: BizColors.muted,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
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
