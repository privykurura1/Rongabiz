import 'package:flutter/material.dart';

import '../app_state.dart';
import '../widgets/app_widgets.dart';
import 'supplier_form_screen.dart';

class SuppliersScreen extends StatefulWidget {
  const SuppliersScreen({super.key, required this.state});

  final AppState state;

  @override
  State<SuppliersScreen> createState() => _SuppliersScreenState();
}

class _SuppliersScreenState extends State<SuppliersScreen> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final suppliers = widget.state.suppliers.where((supplier) {
      final haystack =
          '${supplier.name} ${supplier.products} ${supplier.location}'.toLowerCase();
      return haystack.contains(query.toLowerCase());
    }).toList();

    return AppScaffold(
      title: 'Suppliers',
      subtitle: 'Search, scan and manage your supplier relationships in a cleaner directory.',
      actions: [
        ActionIconButton(
          icon: Icons.person_add_alt_1_rounded,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => SupplierFormScreen(state: widget.state),
            ),
          ),
        ),
      ],
      header: const AppHeaderCard(
        eyebrow: 'SUPPLIER BOOK',
        title: 'Know who supplies\nwhat, and from where.',
        subtitle: 'Store private suppliers and optionally contribute good suppliers to the network with a UI that feels curated and human-made.',
        icon: Icons.hub_outlined,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => SupplierFormScreen(state: widget.state),
          ),
        ),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Supplier'),
      ),
      body: Column(
        children: [
          TextField(
            onChanged: (value) => setState(() => query = value),
            decoration: const InputDecoration(
              hintText: 'Search your suppliers',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: MetricTile(
                  label: 'Your suppliers',
                  value: '${widget.state.suppliers.length}',
                  icon: Icons.inventory_2_outlined,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: MetricTile(
                  label: 'Shared network',
                  value: '${widget.state.networkSupplierCount}',
                  icon: Icons.hub_outlined,
                  accent: BizColors.emerald,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const SectionTitle('Directory'),
          const SectionCaption('Search results are displayed in friendlier supplier cards rather than plain AI-looking rows.'),
          const SizedBox(height: 12),
          if (suppliers.isEmpty)
            AppEmptyState(
              icon: Icons.inventory_2_outlined,
              title: 'Your supplier book is empty',
              message: 'Add the companies you already buy from. You choose whether each supplier stays private or joins the network.',
              action: FilledButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => SupplierFormScreen(state: widget.state),
                  ),
                ),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add supplier'),
              ),
            )
          else
            ...suppliers.map(
              (supplier) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppCard(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: supplier.isNetwork
                              ? BizColors.emerald.withOpacity(.10)
                              : BizColors.blue.withOpacity(.10),
                          borderRadius: BorderRadius.circular(17),
                        ),
                        child: Icon(
                          supplier.isNetwork
                              ? Icons.public_rounded
                              : Icons.lock_outline_rounded,
                          color: supplier.isNetwork ? BizColors.emerald : BizColors.blue,
                        ),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              supplier.name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: BizColors.navy,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              supplier.products,
                              style: const TextStyle(color: BizColors.muted),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 7,
                              runSpacing: 7,
                              children: [
                                if (supplier.location.isNotEmpty)
                                  Pill(
                                    supplier.location,
                                    icon: Icons.location_on_outlined,
                                  ),
                                Pill(
                                  supplier.isNetwork ? 'Network' : 'Private',
                                  icon: supplier.isNetwork
                                      ? Icons.hub_outlined
                                      : Icons.lock_outline,
                                  color: supplier.isNetwork ? BizColors.emerald : BizColors.blue,
                                ),
                                if (supplier.deliveryArea.isNotEmpty)
                                  Pill(
                                    supplier.deliveryArea,
                                    icon: Icons.local_shipping_outlined,
                                    color: BizColors.gold,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
