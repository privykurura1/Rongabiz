import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../account_models.dart';
import '../app_state.dart';
import '../retail_models.dart';
import '../widgets/app_widgets.dart';

class ScanProductScreen extends StatefulWidget {
  const ScanProductScreen({
    super.key,
    required this.state,
    required this.profile,
    required this.shop,
    required this.shift,
  });

  final AppState state;
  final UserProfile profile;
  final Shop shop;
  final WorkShift shift;

  @override
  State<ScanProductScreen> createState() => _ScanProductScreenState();
}

class _ScanProductScreenState extends State<ScanProductScreen> {
  final manualBarcode = TextEditingController();
  bool processing = false;
  String? lastCode;

  Future<void> processCode(String value) async {
    final code = value.trim();
    if (code.isEmpty || processing) return;

    setState(() {
      processing = true;
      lastCode = code;
    });

    try {
      var product = await widget.state.firebase.findProductByBarcode(
        businessId: widget.shop.businessId,
        barcode: code,
      );

      if (product == null) {
        final created = await _showAddProduct(code);
        if (!created) return;

        product = await widget.state.firebase.findProductByBarcode(
          businessId: widget.shop.businessId,
          barcode: code,
        );

        if (product == null) {
          throw StateError('Product was created but could not be reloaded.');
        }
      }

      final stock = await widget.state.firebase.getStockItem(
        businessId: widget.shop.businessId,
        shopId: widget.shop.id,
        productId: product.id,
      );

      if (stock == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${product.name} is known but has no stock in ${widget.shop.name}. Add it from Shop stock first.',
            ),
          ),
        );
        return;
      }

      if (!mounted) return;
      await _showSale(product, stock);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Bad state: ', '')),
        ),
      );
    } finally {
      if (mounted) {
        await Future<void>.delayed(const Duration(milliseconds: 650));
        setState(() => processing = false);
      }
    }
  }

  Future<bool> _showAddProduct(String barcode) async {
    final formKey = GlobalKey<FormState>();
    final name = TextEditingController();
    final cost = TextEditingController();
    final selling = TextEditingController();
    final opening = TextEditingController(text: '1');
    final reorder = TextEditingController(text: '5');
    bool saving = false;

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('New product'),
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
                            const Icon(
                              Icons.qr_code_2_rounded,
                              color: BizColors.blue,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                barcode,
                                style: const TextStyle(
                                  color: BizColors.navy,
                                  fontWeight: FontWeight.w900,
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
                    saving ? null : () => Navigator.of(dialogContext).pop(false),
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
                            Navigator.of(dialogContext).pop(true);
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

    return result == true;
  }

  Future<void> _showSale(
    RetailProduct product,
    StockItem stock,
  ) async {
    int quantity = 1;
    bool saving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          final total = stock.sellingPrice * quantity;
          final profit = (stock.sellingPrice - stock.costPrice) * quantity;
          final canSell = stock.onHand >= quantity && stock.onHand > 0;

          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                4,
                20,
                22 + MediaQuery.of(sheetContext).viewInsets.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: BizColors.emerald.withOpacity(.10),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: const Icon(
                          Icons.shopping_bag_outlined,
                          color: BizColors.emerald,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              product.name,
                              style: const TextStyle(
                                color: BizColors.navy,
                                fontSize: 21,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              '${stock.onHand} in stock • \$${stock.sellingPrice.toStringAsFixed(2)} each',
                              style: const TextStyle(
                                color: BizColors.muted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: MetricTile(
                          label: 'Sale total',
                          value: '\$${total.toStringAsFixed(2)}',
                          icon: Icons.payments_outlined,
                          accent: BizColors.blue,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: MetricTile(
                          label: 'Gross profit',
                          value: '\$${profit.toStringAsFixed(2)}',
                          icon: Icons.trending_up_rounded,
                          accent: BizColors.emerald,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      const Text(
                        'Quantity',
                        style: TextStyle(
                          color: BizColors.navy,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const Spacer(),
                      IconButton.filledTonal(
                        onPressed: quantity > 1
                            ? () => setSheetState(() => quantity--)
                            : null,
                        icon: const Icon(Icons.remove_rounded),
                      ),
                      SizedBox(
                        width: 54,
                        child: Text(
                          '$quantity',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: BizColors.navy,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      IconButton.filledTonal(
                        onPressed: quantity < stock.onHand
                            ? () => setSheetState(() => quantity++)
                            : null,
                        icon: const Icon(Icons.add_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: !canSell || saving
                          ? null
                          : () async {
                              setSheetState(() => saving = true);
                              try {
                                await widget.state.firebase.recordSale(
                                  worker: widget.profile,
                                  shop: widget.shop,
                                  shift: widget.shift,
                                  product: product,
                                  quantity: quantity,
                                );

                                if (sheetContext.mounted) {
                                  Navigator.of(sheetContext).pop();
                                }

                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        '${product.name} × $quantity sold. Stock updated.',
                                      ),
                                    ),
                                  );
                                }
                              } catch (e) {
                                setSheetState(() => saving = false);
                                if (sheetContext.mounted) {
                                  ScaffoldMessenger.of(sheetContext).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        e
                                            .toString()
                                            .replaceFirst('Bad state: ', ''),
                                      ),
                                    ),
                                  );
                                }
                              }
                            },
                      icon: const Icon(Icons.point_of_sale_rounded),
                      label: Text(
                        stock.onHand == 0
                            ? 'Out of stock'
                            : 'Confirm \$${total.toStringAsFixed(2)} sale',
                      ),
                    ),
                  ),
                ],
              ),
            ),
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
      appBar: AppBar(title: Text('Sell • ${widget.shop.name}')),
      body: AppBackground(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
          children: [
            const PremiumHero(
              eyebrow: 'FAST CHECKOUT',
              title: 'Scan.\nConfirm. Sold.',
              subtitle:
                  'Scan the customer product. RongaBiz calculates the sale and profit, then reduces shop stock automatically.',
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
                        final value = capture.barcodes.first.rawValue?.trim() ?? '';
                        if (value.isNotEmpty) processCode(value);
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
                  Expanded(
                    child: TextField(
                      controller: manualBarcode,
                      decoration: const InputDecoration(
                        labelText: 'Enter barcode manually',
                        prefixIcon: Icon(Icons.keyboard_rounded),
                      ),
                      onSubmitted: processCode,
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed:
                        processing ? null : () => processCode(manualBarcode.text),
                    child: const Text('Find'),
                  ),
                ],
              ),
            ),
            if (lastCode != null) ...[
              const SizedBox(height: 10),
              Pill(
                'Last scan: $lastCode',
                icon: Icons.qr_code_2_rounded,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
