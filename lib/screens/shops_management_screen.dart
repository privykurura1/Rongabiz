import 'package:flutter/material.dart';

import '../account_models.dart';
import '../app_state.dart';
import '../widgets/app_widgets.dart';

class ShopsManagementScreen extends StatelessWidget {
  const ShopsManagementScreen({
    super.key,
    required this.state,
    required this.businessId,
  });

  final AppState state;
  final String businessId;

  Future<void> addShop(BuildContext context) async {
    final formKey = GlobalKey<FormState>();
    final name = TextEditingController();
    final location = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Add shop'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Shop name',
                  hintText: 'CBD Shop',
                  prefixIcon: Icon(Icons.storefront_outlined),
                ),
                validator: (value) =>
                    (value ?? '').trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: location,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Location',
                  hintText: 'Harare CBD',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
                validator: (value) =>
                    (value ?? '').trim().isEmpty ? 'Required' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              await state.firebase.createShop(
                businessId: businessId,
                name: name.text,
                location: location.text,
              );
              if (dialogContext.mounted) {
                Navigator.of(dialogContext).pop();
              }
            },
            child: const Text('Create shop'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Shops',
      subtitle: 'Add branches and keep each location cleanly separated for workers, stock and shift activity.',
      actions: [
        ActionIconButton(
          icon: Icons.add_business_rounded,
          onTap: () => addShop(context),
        ),
      ],
      header: const AppHeaderCard(
        eyebrow: 'MULTI-SHOP SETUP',
        title: 'Each branch\nproperly organised.',
        subtitle: 'Workers are assigned to one or more shops, so a good shop structure is the foundation of a strong UI and workflow.',
        icon: Icons.store_mall_directory_outlined,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => addShop(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add shop'),
      ),
      body: StreamBuilder<List<Shop>>(
        stream: state.firebase.shopsStream(businessId),
        builder: (context, snapshot) {
          final shops = snapshot.data ?? const <Shop>[];
          if (shops.isEmpty) {
            return AppEmptyState(
              icon: Icons.storefront_outlined,
              title: 'Create your first shop',
              message: 'Each worker account is assigned to one or more shops. Start by adding the branches you operate.',
              action: FilledButton.icon(
                onPressed: () => addShop(context),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add shop'),
              ),
            );
          }

          return Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: MetricTile(
                      label: 'Total shops',
                      value: '${shops.length}',
                      icon: Icons.storefront_outlined,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: MetricTile(
                      label: 'Active',
                      value: '${shops.where((s) => s.active).length}',
                      icon: Icons.verified_outlined,
                      accent: BizColors.emerald,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const SectionTitle('Branch list'),
              const SectionCaption('A more intentional card layout makes branches easier to scan than plain generated-looking list tiles.'),
              const SizedBox(height: 12),
              ...shops.map((shop) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AppCard(
                      child: Row(
                        children: [
                          Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              color: BizColors.blue.withOpacity(.10),
                              borderRadius: BorderRadius.circular(17),
                            ),
                            child: const Icon(Icons.store_rounded, color: BizColors.blue),
                          ),
                          const SizedBox(width: 13),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  shop.name,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w900,
                                    color: BizColors.navy,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  shop.location,
                                  style: const TextStyle(color: BizColors.muted),
                                ),
                              ],
                            ),
                          ),
                          Pill(
                            shop.active ? 'ACTIVE' : 'OFF',
                            icon: shop.active
                                ? Icons.check_circle_outline
                                : Icons.pause_circle_outline,
                            color: shop.active ? BizColors.emerald : BizColors.muted,
                          ),
                        ],
                      ),
                    ),
                  )),
            ],
          );
        },
      ),
    );
  }
}
