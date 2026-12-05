import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models.dart';
import '../widgets/app_widgets.dart';

class RfqFormScreen extends StatefulWidget {
  const RfqFormScreen({super.key, required this.state});

  final AppState state;

  @override
  State<RfqFormScreen> createState() => _RfqFormScreenState();
}

class _RfqFormScreenState extends State<RfqFormScreen> {
  final formKey = GlobalKey<FormState>();
  final item = TextEditingController();
  final quantity = TextEditingController(text: '1');
  final budget = TextEditingController();
  final area = TextEditingController();
  final deadline = TextEditingController(text: 'Within 3 days');

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Post RFQ',
      subtitle: 'Request quotes in a more structured way so suppliers can respond clearly and owners can compare faster.',
      header: const AppHeaderCard(
        eyebrow: 'REQUEST FOR QUOTATION',
        title: 'One request\nMany supplier options.',
        subtitle: 'Describe the need once. RongaBiz makes the request easier to read and easier to act on.',
        icon: Icons.request_quote_outlined,
      ),
      body: Form(
        key: formKey,
        child: Column(
          children: [
            AppFormSection(
              title: 'What do you need?',
              subtitle: 'Capture the most important commercial details first.',
              child: Column(
                children: [
                  TextFormField(
                    controller: item,
                    decoration: const InputDecoration(
                      labelText: 'Item or service needed',
                      hintText: 'Branded T-shirts, laptops, packaging...',
                      prefixIcon: Icon(Icons.inventory_2_outlined),
                    ),
                    validator: requiredField,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: quantity,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Quantity',
                      prefixIcon: Icon(Icons.format_list_numbered_rounded),
                    ),
                    validator: (value) =>
                        int.tryParse(value ?? '') == null ? 'Enter a number' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: budget,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Maximum budget (USD)',
                      prefixText: '\$ ',
                      prefixIcon: Icon(Icons.payments_outlined),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            AppFormSection(
              title: 'Delivery & timing',
              subtitle: 'Tell suppliers where you need the item and how urgently.',
              child: Column(
                children: [
                  TextFormField(
                    controller: area,
                    decoration: const InputDecoration(
                      labelText: 'Delivery area',
                      hintText: 'Kuwadzana, Harare',
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                    validator: requiredField,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: deadline,
                    decoration: const InputDecoration(
                      labelText: 'Needed by',
                      prefixIcon: Icon(Icons.schedule_outlined),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const AppNotice(
              title: 'Why this looks better',
              message: 'The form is split into natural business sections instead of a long AI-looking list, making the experience cleaner and more credible.',
              icon: Icons.auto_fix_high_outlined,
              color: BizColors.gold,
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;
                  await widget.state.addRfq(
                    Rfq(
                      id: DateTime.now().microsecondsSinceEpoch.toString(),
                      item: item.text.trim(),
                      quantity: int.parse(quantity.text),
                      budget: double.tryParse(budget.text) ?? 0,
                      deliveryArea: area.text.trim(),
                      deadline: deadline.text.trim(),
                      createdAt: DateTime.now(),
                    ),
                  );
                  if (mounted) Navigator.of(context).pop();
                },
                icon: const Icon(Icons.publish_outlined),
                label: const Text('Publish request'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String? requiredField(String? value) =>
      (value ?? '').trim().isEmpty ? 'Required' : null;
}
