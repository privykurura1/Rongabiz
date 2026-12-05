import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../account_models.dart';
import '../app_state.dart';
import '../retail_models.dart';
import '../widgets/app_widgets.dart';

class StockIntakeScreen extends StatefulWidget {
  const StockIntakeScreen({
    super.key,
    required this.state,
    required this.profile,
    required this.shop,
  });

  final AppState state;
  final UserProfile profile;
  final Shop shop;

  @override
  State<StockIntakeScreen> createState() => _StockIntakeScreenState();
}

class _StockIntakeScreenState extends State<StockIntakeScreen> {
  bool processing = false;
  String? lastCode;

  Future<void> _handleCode(String raw) async {
    final code = raw.trim();
    if (code.isEmpty || processing) return;

    setState(() {
      processing = true;
      lastCode = code;
    });

    try {
      final product = await widget.state.firebase.findProductByBarcode(
        businessId: widget.shop.businessId,
        barcode: code,
      );

      if (product == null) {
        await _createScannedProduct(code);
      } else {
        final stock = await widget.state.firebase.getStockItem(
          businessId: widget.shop.businessId,
          shopId: widget.shop.id,
          productId: product.id,
        );

        if (stock == null) {
          await _addExistingProduct(product);
        } else {
          await _receiveExisting(stock);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e.toString().replaceFirst('Bad state: ', ''),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        await Future<void>.delayed(const Duration(milliseconds: 650));
        setState(() => processing = false);
      }
    }
  }

  Future<void> _receiveExisting(StockItem item) async {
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Pill(
                '${item.onHand} currently in stock',
                icon: Icons.inventory_2_outlined,
                color: item.lowStock ? Colors.orange : BizColors.emerald,
              ),
              const SizedBox(height: 16),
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
                  if (number == null || number <= 0) {
                    return 'Enter a quantity greater than 0';
                  }
                  return null;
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
            child: const Text('Add stock'),
          ),
        ],
      ),
    );

    if (quantity == null) return;

    await widget.state.firebase.receiveStock(
      worker: widget.profile,
      shop: widget.shop,
      productId: item.productId,
      quantity: quantity,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${item.name}: +$quantity units added to ${widget.shop.name}.',
          ),
        ),
      );
    }
  }

  Future<void> _addExistingProduct(RetailProduct product) async {
    final controller = TextEditingController(text: '1');
    final formKey = GlobalKey<FormState>();

    final quantity = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Add ${product.name} to this shop'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Opening quantity',
              prefixIcon: Icon(Icons.inventory_2_outlined),
            ),
            validator: (value) {
              final number = int.tryParse(value ?? '');
              return number == null || number < 0 ? 'Enter a valid quantity' : null;
            },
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
            child: const Text('Add to shop'),
          ),
        ],
      ),
    );

    if (quantity == null) return;

    await widget.state.firebase.addProductToShop(
      worker: widget.profile,
      shop: widget.shop,
      name: product.name,
      barcode: product.barcode,
      costPrice: product.costPrice,
      sellingPrice: product.sellingPrice,
      openingQuantity: quantity,
      reorderLevel: product.reorderLevel,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${product.name} added to ${widget.shop.name}.')),
      );
    }
  }

  Future<void> _createScannedProduct(String barcode) async {
    final formKey = GlobalKey<FormState>();
    final name = TextEditingController();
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
            title: const Text('New scanned product'),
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
                          color: BizColors.blue.withOpacity(.07),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.qr_code_2_rounded, color: BizColors.blue),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                barcode,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: BizColors.navy,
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
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: cost,
                              keyboardType:
                                  const TextInputType.numberWithOptions(decimal: true),
                              decoration: const InputDecoration(
                                labelText: 'Cost',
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
                                labelText: 'Selling',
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
                              decoration: const InputDecoration(labelText: 'Quantity'),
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
                          await widget.state.firebase.addProductToShop(
                            worker: widget.profile,
                            shop: widget.shop,
                            name: name.text,
                            barcode: barcode,
                            costPrice: double.parse(cost.text),
                            sellingPrice: double.parse(selling.text),
                            openingQuantity: int.parse(opening.text),
                            reorderLevel: int.parse(reorder.text),
                          );
                          if (dialogContext.mounted) {
                            Navigator.of(dialogContext).pop();
                          }
                          if (mounted) {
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
                    : const Text('Save product'),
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
      appBar: AppBar(title: const Text('Scan stock')),
      body: AppBackground(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
          children: [
            const PremiumHero(
              eyebrow: 'SMART STOCK INTAKE',
              title: 'Scan it.\nStock it.',
              subtitle:
                  'Point the camera at a QR code or barcode. RongaBiz will identify the product and update this shop.',
              icon: Icons.qr_code_scanner_rounded,
            ),
            const SizedBox(height: 18),
            ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: SizedBox(
                height: 330,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    MobileScanner(
                      onDetect: (capture) {
                        if (processing || capture.barcodes.isEmpty) return;
                        final code = capture.barcodes.first.rawValue ?? '';
                        if (code.trim().isNotEmpty) _handleCode(code);
                      },
                    ),
                    IgnorePointer(
                      child: Center(
                        child: Container(
                          width: 250,
                          height: 150,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: Colors.white, width: 3),
                          ),
                        ),
                      ),
                    ),
                    if (processing)
                      Container(
                        color: Colors.black38,
                        child: const Center(
                          child: CircularProgressIndicator(color: Colors.white),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            AppCard(
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, color: BizColors.blue),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      lastCode == null
                          ? 'Products without a QR or barcode can be added manually from the Stock screen.'
                          : 'Last scan: $lastCode',
                      style: const TextStyle(color: BizColors.muted, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
