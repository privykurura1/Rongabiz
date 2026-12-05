import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models.dart';
import '../widgets/app_widgets.dart';

class SupplierFormScreen extends StatefulWidget {
  const SupplierFormScreen({super.key, required this.state});

  final AppState state;

  @override
  State<SupplierFormScreen> createState() => _SupplierFormScreenState();
}

class _SupplierFormScreenState extends State<SupplierFormScreen> {
  final formKey = GlobalKey<FormState>();
  final name = TextEditingController();
  final products = TextEditingController();
  final location = TextEditingController();
  final phone = TextEditingController();
  final delivery = TextEditingController();
  final price = TextEditingController();
  bool isNetwork = false;

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Add supplier',
      subtitle: 'Build a clean supplier book for your business and choose whether each contact stays private or becomes part of the network.',
      header: const AppHeaderCard(
        eyebrow: 'SUPPLIER DIRECTORY',
        title: 'Better supplier\nrecords, faster sourcing.',
        subtitle: 'Capture who they are, what they supply and where they deliver. Keep the UI clean and the data easy to scan.',
        icon: Icons.inventory_2_outlined,
      ),
      body: Form(
        key: formKey,
        child: Column(
          children: [
            AppFormSection(
              title: 'Supplier details',
              subtitle: 'Save the main identity and contact information you need most often.',
              child: Column(
                children: [
                  TextFormField(
                    controller: name,
                    decoration: const InputDecoration(
                      labelText: 'Supplier name',
                      prefixIcon: Icon(Icons.business_outlined),
                    ),
                    validator: requiredField,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: products,
                    decoration: const InputDecoration(
                      labelText: 'Products / services supplied',
                      hintText: 'Packaging, laptops, paint...',
                      prefixIcon: Icon(Icons.category_outlined),
                    ),
                    validator: requiredField,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: location,
                    decoration: const InputDecoration(
                      labelText: 'Location',
                      hintText: 'Graniteside, Harare',
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                    validator: requiredField,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: phone,
                    decoration: const InputDecoration(
                      labelText: 'Phone / WhatsApp',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            AppFormSection(
              title: 'Delivery & pricing',
              subtitle: 'Save the information that helps you compare suppliers quickly later.',
              child: Column(
                children: [
                  TextFormField(
                    controller: delivery,
                    decoration: const InputDecoration(
                      labelText: 'Delivery area',
                      hintText: 'Harare, Chitungwiza, Ruwa',
                      prefixIcon: Icon(Icons.local_shipping_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: price,
                    decoration: const InputDecoration(
                      labelText: 'Price note',
                      hintText: 'Bulk pricing available',
                      prefixIcon: Icon(Icons.sell_outlined),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Visibility',
                    style: TextStyle(
                      color: BizColors.navy,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Choose whether this supplier is private to your business or discoverable by the wider RongaBiz supplier network.',
                    style: TextStyle(color: BizColors.muted, height: 1.45),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    decoration: BoxDecoration(
                      color: isNetwork ? BizColors.mint : Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: BizColors.line),
                    ),
                    child: SwitchListTile.adaptive(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      title: const Text(
                        'Add to RongaBiz Supplier Network',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                      subtitle: Text(
                        isNetwork
                            ? 'Other businesses can discover this supplier.'
                            : 'This supplier remains private to your business.',
                      ),
                      value: isNetwork,
                      onChanged: (value) => setState(() => isNetwork = value),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const AppNotice(
              title: 'UI note',
              message: 'Shorter, clearer labels and grouped sections make this page feel more human-designed and easier for your users to trust.',
              icon: Icons.draw_outlined,
              color: BizColors.emerald,
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;
                  await widget.state.addSupplier(
                    Supplier(
                      id: DateTime.now().microsecondsSinceEpoch.toString(),
                      name: name.text.trim(),
                      products: products.text.trim(),
                      location: location.text.trim(),
                      phone: phone.text.trim(),
                      deliveryArea: delivery.text.trim(),
                      isNetwork: isNetwork,
                      priceNote: price.text.trim(),
                    ),
                  );
                  if (mounted) Navigator.of(context).pop();
                },
                icon: const Icon(Icons.save_outlined),
                label: const Text('Save supplier'),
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
