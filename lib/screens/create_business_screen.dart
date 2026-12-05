import 'package:flutter/material.dart';

import '../app_state.dart';
import '../widgets/app_widgets.dart';

class CreateBusinessScreen extends StatefulWidget {
  const CreateBusinessScreen({super.key, required this.state});

  final AppState state;

  @override
  State<CreateBusinessScreen> createState() => _CreateBusinessScreenState();
}

class _CreateBusinessScreenState extends State<CreateBusinessScreen> {
  final controller = TextEditingController();
  final formKey = GlobalKey<FormState>();
  bool loading = false;

  Future<void> create() async {
    if (!formKey.currentState!.validate()) return;
    setState(() => loading = true);
    try {
      await widget.state.firebase.createBusiness(controller.text);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not create business: $e')),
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
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const BrandMark(size: 60),
                    const SizedBox(height: 22),
                    const AppHeaderCard(
                      eyebrow: 'OWNER SETUP',
                      title: 'Create the business\ncommand center.',
                      subtitle: 'This becomes the parent business for your shops, workers, stock, permissions, shifts and reports.',
                      icon: Icons.apartment_rounded,
                    ),
                    const SizedBox(height: 18),
                    AppFormSection(
                      title: 'Business identity',
                      subtitle: 'Use the real business name so the app feels more trustworthy and structured from the very first screen.',
                      child: Form(
                        key: formKey,
                        child: Column(
                          children: [
                            TextFormField(
                              controller: controller,
                              textCapitalization: TextCapitalization.words,
                              decoration: const InputDecoration(
                                labelText: 'Business name',
                                hintText: 'Kurura Stores',
                                prefixIcon: Icon(Icons.storefront_outlined),
                              ),
                              validator: (value) =>
                                  (value ?? '').trim().isEmpty
                                      ? 'Enter your business name'
                                      : null,
                            ),
                            const SizedBox(height: 14),
                            const AppNotice(
                              title: 'Next step',
                              message: 'After this, you will add shops and then assign workers with role-based rights such as sell-only or stock-only access.',
                              icon: Icons.arrow_forward_rounded,
                              color: BizColors.emerald,
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: loading ? null : create,
                                icon: const Icon(Icons.rocket_launch_outlined),
                                label: loading
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text('Create business'),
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
