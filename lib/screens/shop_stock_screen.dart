import 'package:flutter/material.dart';

import '../account_models.dart';
import '../app_state.dart';
import '../retail_models.dart';
import '../widgets/app_widgets.dart';
import 'stock_intake_screen.dart';

class ShopStockScreen extends StatelessWidget {
  const ShopStockScreen({
    super.key,
    required this.state,
    required this.profile,
    required this.shop,
  });

  final AppState state;
  final UserProfile profile;
  final Shop shop;

  Future<void> _showAddStockOptions(BuildContext context) async {
    final canAdd = profile.can(WorkerPermission.addProducts);
    final canReceive = profile.can(WorkerPermission.receiveStock);
    if (!canAdd && !canReceive) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your owner has not given you stock-management rights.')),
      );
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Add stock',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: BizColors.navy,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Scanning is fastest. Use manual entry when a product has no QR code or barcode.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: BizColors.muted, fontSize: 12),
                ),
                const SizedBox(height: 18),
                if (canReceive)
                  PremiumListTile(
                    icon: Icons.qr_code_scanner_rounded,
                    title: 'Receive by QR / barcode',
                    subtitle: 'Scan an existing product and increase stock',
                    accent: BizColors.blue,
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => StockIntakeScreen(
                            state: state,
                            profile: profile,
                            shop: shop,
                          ),
                        ),
                      );
                    },
                  ),
                if (canReceive && canAdd) const SizedBox(height: 10),
                if (canAdd)
                  PremiumListTile(
                    icon: Icons.edit_note_rounded,
                    title: 'Add new product',
                    subtitle: 'Create a product that is not yet in the system',
                    accent: BizColors.emerald,
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _addManualProduct(context);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _receiveStock(BuildContext context, StockItem item) async {
    if (!profile.can(WorkerPermission.receiveStock)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You can view stock, but you do not have permission to receive stock.')),
      );
      return;
    }
    final controller = TextEditingController(text: '1');
    final formKey = GlobalKey<FormState>();

    final quantity = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Receive ${item.name}'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppCard(
                child: Row(
                  children: [
                    const Icon(Icons.inventory_2_outlined, color: BizColors.blue),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${item.onHand} units currently available',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: controller,
                autofocus: true,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Quantity received',
                  prefixIcon: Icon(Icons.add_box_outlined),
                ),
                validator: (value) {
                  final number = int.tryParse(value ?? '');
                  return number == null || number <= 0
                      ? 'Enter a quantity greater than 0'
                      : null;
                },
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
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.of(dialogContext).pop(int.parse(controller.text));
            },
            child: const Text('Receive stock'),
          ),
        ],
      ),
    );

    if (quantity == null) return;

    try {
      await state.firebase.receiveStock(
        worker: profile,
        shop: shop,
        productId: item.productId,
        quantity: quantity,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${item.name}: +$quantity units received.')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Bad state: ', ''))),
        );
      }
    }
  }

  Future<void> _addManualProduct(BuildContext context) async {
    if (!profile.can(WorkerPermission.addProducts)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You do not have permission to add new products.')),
      );
      return;
    }
    final formKey = GlobalKey<FormState>();
    final name = TextEditingController();
    final optionalCode = TextEditingController();
    final cost = TextEditingController();
    final selling = TextEditingController();
    final opening = TextEditingController(text: '1');
    final reorder = TextEditingController(text: '5');
    bool saving = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Add product manually'),
            content: SizedBox(
              width: 480,
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: BizColors.emerald.withOpacity(.08),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.touch_app_rounded, color: BizColors.emerald),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'No QR code? No problem. The code field below is optional.',
                                style: TextStyle(
                                  color: BizColors.navy,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: name,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Product name',
                          prefixIcon: Icon(Icons.inventory_2_outlined),
                        ),
                        validator: (value) =>
                            (value ?? '').trim().isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: optionalCode,
                        decoration: const InputDecoration(
                          labelText: 'QR / barcode (optional)',
                          prefixIcon: Icon(Icons.qr_code_2_rounded),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: cost,
                              keyboardType:
                                  const TextInputType.numberWithOptions(decimal: true),
                              decoration: const InputDecoration(
                                labelText: 'Cost price',
                                prefixText: '\$ ',
                              ),
                              validator: _numberValidator,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: selling,
                              keyboardType:
                                  const TextInputType.numberWithOptions(decimal: true),
                              decoration: const InputDecoration(
                                labelText: 'Selling price',
                                prefixText: '\$ ',
                              ),
                              validator: _numberValidator,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: opening,
                              keyboardType: TextInputType.number,
                              decoration:
                                  const InputDecoration(labelText: 'Opening stock'),
                              validator: _integerValidator,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: reorder,
                              keyboardType: TextInputType.number,
                              decoration:
                                  const InputDecoration(labelText: 'Low-stock level'),
                              validator: _integerValidator,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed:
                    saving ? null : () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: saving
                    ? null
                    : () async {
                        if (!formKey.currentState!.validate()) return;
                        setDialogState(() => saving = true);

                        try {
                          await state.firebase.addProductToShop(
                            worker: profile,
                            shop: shop,
                            name: name.text,
                            barcode: optionalCode.text,
                            costPrice: double.parse(cost.text),
                            sellingPrice: double.parse(selling.text),
                            openingQuantity: int.parse(opening.text),
                            reorderLevel: int.parse(reorder.text),
                          );

                          if (dialogContext.mounted) {
                            Navigator.of(dialogContext).pop();
                          }
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('${name.text} added to stock.')),
                            );
                          }
                        } catch (e) {
                          setDialogState(() => saving = false);
                          if (dialogContext.mounted) {
                            ScaffoldMessenger.of(dialogContext).showSnackBar(
                              SnackBar(
                                content: Text(
                                  e.toString().replaceFirst('Bad state: ', ''),
                                ),
                              ),
                            );
                          }
                        }
                      },
                child: saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Add product'),
              ),
            ],
          );
        },
      ),
    );
  }

  static String? _numberValidator(String? value) {
    final number = double.tryParse((value ?? '').trim());
    return number == null || number < 0 ? 'Invalid' : null;
  }

  static String? _integerValidator(String? value) {
    final number = int.tryParse((value ?? '').trim());
    return number == null || number < 0 ? 'Invalid' : null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${shop.name} stock'),
        actions: [
          if (profile.can(WorkerPermission.addProducts) ||
              profile.can(WorkerPermission.receiveStock))
            IconButton(
              tooltip: 'Manage stock',
              onPressed: () => _showAddStockOptions(context),
              icon: const Icon(Icons.add_box_outlined),
            ),
        ],
      ),
      body: AppBackground(
        child: StreamBuilder<List<StockItem>>(
          stream: state.firebase.stockStream(
            businessId: shop.businessId,
            shopId: shop.id,
          ),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('Could not load stock: ${snapshot.error}'),
                ),
              );
            }

            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final items = snapshot.data!;
            final stockValue = items.fold<double>(
              0,
              (sum, item) => sum + item.costPrice * item.onHand,
            );
            final retailValue = items.fold<double>(
              0,
              (sum, item) => sum + item.sellingPrice * item.onHand,
            );
            final lowCount = items.where((item) => item.lowStock).length;

            return ListView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 110),
              children: [
                PremiumHero(
                  eyebrow: 'STOCK CONTROL',
                  title: items.isEmpty
                      ? 'Build your first\nstock list.'
                      : '${items.length} products.\nOne clear view.',
                  subtitle:
                      'Scan incoming products, receive stock and catch shortages before they become lost sales.',
                  icon: Icons.inventory_2_rounded,
                  action: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: BizColors.navy,
                      ),
                      onPressed: () => _showAddStockOptions(context),
                      icon: const Icon(Icons.qr_code_scanner_rounded),
                      label: const Text('Add stock'),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: MetricTile(
                        label: 'Cost value',
                        value: '\$${stockValue.toStringAsFixed(0)}',
                        icon: Icons.account_balance_wallet_outlined,
                        accent: BizColors.blue,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: MetricTile(
                        label: 'Retail value',
                        value: '\$${retailValue.toStringAsFixed(0)}',
                        icon: Icons.trending_up_rounded,
                        accent: BizColors.emerald,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: MetricTile(
                        label: 'Products',
                        value: '${items.length}',
                        icon: Icons.category_outlined,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: MetricTile(
                        label: 'Low stock',
                        value: '$lowCount',
                        icon: Icons.warning_amber_rounded,
                        accent: lowCount > 0 ? Colors.orange : BizColors.emerald,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                SectionTitle(
                  'Current stock',
                  trailing: TextButton.icon(
                    onPressed: () => _showAddStockOptions(context),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Add'),
                  ),
                ),
                const SizedBox(height: 10),
                if (items.isEmpty)
                  AppCard(
                    child: Column(
                      children: [
                        Container(
                          width: 62,
                          height: 62,
                          decoration: BoxDecoration(
                            color: BizColors.blue.withOpacity(.08),
                            borderRadius: BorderRadius.circular(22),
                          ),
                          child: const Icon(
                            Icons.qr_code_scanner_rounded,
                            size: 31,
                            color: BizColors.blue,
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'No stock yet',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                            color: BizColors.navy,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Scan a product QR/barcode or add it manually if it has no code.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: BizColors.muted),
                        ),
                      ],
                    ),
                  )
                else
                  ...items.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AppCard(
                        onTap: profile.can(WorkerPermission.receiveStock)
                            ? () => _receiveStock(context, item)
                            : null,
                        child: Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: item.lowStock
                                    ? Colors.orange.withOpacity(.10)
                                    : BizColors.emerald.withOpacity(.09),
                                borderRadius: BorderRadius.circular(17),
                              ),
                              child: Icon(
                                item.lowStock
                                    ? Icons.warning_amber_rounded
                                    : Icons.inventory_2_outlined,
                                color:
                                    item.lowStock ? Colors.orange : BizColors.emerald,
                              ),
                            ),
                            const SizedBox(width: 13),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.name,
                                    style: const TextStyle(
                                      color: BizColors.navy,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    item.barcode.trim().isEmpty
                                        ? 'Manual item • \$${item.sellingPrice.toStringAsFixed(2)}'
                                        : '${item.barcode} • \$${item.sellingPrice.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      color: BizColors.muted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '${item.onHand}',
                                  style: const TextStyle(
                                    color: BizColors.navy,
                                    fontSize: 24,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                Text(
                                  item.lowStock ? 'LOW' : 'IN STOCK',
                                  style: TextStyle(
                                    color:
                                        item.lowStock ? Colors.orange : BizColors.emerald,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
      floatingActionButton: profile.can(WorkerPermission.addProducts) ||
              profile.can(WorkerPermission.receiveStock)
          ? FloatingActionButton.extended(
              onPressed: () => _showAddStockOptions(context),
              icon: const Icon(Icons.add_box_outlined),
              label: const Text('Manage stock'),
            )
          : null,
    );
  }
}
