import 'package:flutter/material.dart';

import '../account_models.dart';
import '../app_state.dart';
import '../widgets/app_widgets.dart';
import 'scan_product_screen.dart';
import 'shift_sales_screen.dart';
import 'shop_stock_screen.dart';

class WorkerWorkspace extends StatefulWidget {
  const WorkerWorkspace({
    super.key,
    required this.state,
    required this.profile,
  });

  final AppState state;
  final UserProfile profile;

  @override
  State<WorkerWorkspace> createState() => _WorkerWorkspaceState();
}

class _WorkerWorkspaceState extends State<WorkerWorkspace> {
  late Future<List<Shop>> shopsFuture;
  Shop? selectedShop;
  WorkShift? shift;
  bool loadingShift = false;
  String? _loadedShiftShopId;

  @override
  void initState() {
    super.initState();
    shopsFuture = widget.state.firebase.getAssignedShops(widget.profile);
  }

  Future<void> chooseShop(Shop shop) async {
    setState(() {
      selectedShop = shop;
      shift = null;
      loadingShift = true;
    });

    try {
      final open = await widget.state.firebase.currentOpenShift(
        worker: widget.profile,
        shopId: shop.id,
      );

      if (!mounted || selectedShop?.id != shop.id) return;

      setState(() {
        shift = open;
        _loadedShiftShopId = shop.id;
        loadingShift = false;
      });
    } catch (e) {
      if (!mounted || selectedShop?.id != shop.id) return;

      setState(() {
        _loadedShiftShopId = shop.id;
        loadingShift = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load shift: $e')),
      );
    }
  }

  Future<void> openShift() async {
    final shop = selectedShop;
    if (shop == null) return;

    setState(() => loadingShift = true);
    try {
      shift = await widget.state.firebase.openShift(
        worker: widget.profile,
        shop: shop,
      );
      _loadedShiftShopId = shop.id;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open shift: $e')),
        );
      }
    }
    if (mounted) setState(() => loadingShift = false);
  }

  Future<void> closeShift() async {
    final shop = selectedShop;
    final currentShift = shift;
    if (shop == null || currentShift == null) return;

    final cash = TextEditingController(text: '0');
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Close shift'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: BizColors.blue.withOpacity(.07),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.auto_awesome_rounded, color: BizColors.blue),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'RongaBiz will generate the shift report automatically after you declare the physical cash.',
                        style: TextStyle(
                          color: BizColors.navy,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: cash,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Physical cash declared',
                  prefixText: '\$ ',
                  prefixIcon: Icon(Icons.payments_outlined),
                ),
                validator: (value) =>
                    double.tryParse(value ?? '') == null
                        ? 'Enter a valid amount'
                        : null,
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

              try {
                await widget.state.firebase.closeShift(
                  worker: widget.profile,
                  shop: shop,
                  shift: currentShift,
                  cashDeclared: double.parse(cash.text),
                );

                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }

                if (mounted) {
                  setState(() {
                    shift = null;
                    _loadedShiftShopId = shop.id;
                  });
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Shift closed. Report generated successfully.',
                      ),
                    ),
                  );
                }
              } catch (e) {
                if (dialogContext.mounted) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    SnackBar(content: Text('Could not close shift: $e')),
                  );
                }
              }
            },
            child: const Text('Close & generate report'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.profile.active) {
      return Scaffold(
        body: AppBackground(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: AppCard(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: Colors.redAccent.withOpacity(.08),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: const Icon(
                        Icons.lock_person_outlined,
                        size: 32,
                        color: Colors.redAccent,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Account deactivated',
                      style: TextStyle(
                        color: BizColors.navy,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 7),
                    const Text(
                      'The business owner has disabled this worker account.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: BizColors.muted),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: widget.state.firebase.signOut,
                      child: const Text('Sign out'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return FutureBuilder<List<Shop>>(
      future: shopsFuture,
      builder: (context, snapshot) {
        final shops = snapshot.data ?? const <Shop>[];

        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (shops.isEmpty) {
          return Scaffold(
            appBar: AppBar(
              title: const Text('RongaBiz'),
              actions: [
                IconButton(
                  onPressed: widget.state.firebase.signOut,
                  icon: const Icon(Icons.logout_rounded),
                ),
              ],
            ),
            body: const AppBackground(
              child: Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'No shop has been assigned to this account.',
                    style: TextStyle(color: BizColors.muted),
                  ),
                ),
              ),
            ),
          );
        }

        selectedShop ??= shops.first;

        final currentShop = selectedShop!;
        if (!loadingShift && _loadedShiftShopId != currentShop.id) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted &&
                selectedShop?.id == currentShop.id &&
                !loadingShift &&
                _loadedShiftShopId != currentShop.id) {
              chooseShop(currentShop);
            }
          });
        }

        final shop = currentShop;
        final isLive = shift != null;
        final canSell = widget.profile.can(WorkerPermission.sellProducts);
        final canViewProducts = widget.profile.can(WorkerPermission.viewProducts);
        final canAddProducts = widget.profile.can(WorkerPermission.addProducts);
        final canReceiveStock = widget.profile.can(WorkerPermission.receiveStock);
        final canViewShiftSales = widget.profile.can(WorkerPermission.viewShiftSales);
        final canManageShifts = widget.profile.can(WorkerPermission.manageShifts);
        final canOpenStock = canViewProducts || canAddProducts || canReceiveStock;

        return Scaffold(
          body: AppBackground(
            child: SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 30),
                children: [
                  Row(
                    children: [
                      const BrandMark(size: 48),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Hi, ${widget.profile.name}',
                              style: const TextStyle(
                                color: BizColors.navy,
                                fontSize: 21,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -.4,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Pill(
                              widget.profile.role.toUpperCase(),
                              icon: widget.profile.isManager
                                  ? Icons.supervisor_account_outlined
                                  : Icons.point_of_sale_outlined,
                              color: BizColors.emerald,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Sign out',
                        onPressed: widget.state.firebase.signOut,
                        icon: const Icon(Icons.logout_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  AppCard(
                    padding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
                    child: DropdownButtonFormField<String>(
                      initialValue: shop.id,
                      decoration: const InputDecoration(
                        labelText: 'Working shop',
                        prefixIcon: Icon(Icons.storefront_outlined),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        fillColor: Colors.transparent,
                      ),
                      items: shops
                          .map(
                            (item) => DropdownMenuItem(
                              value: item.id,
                              child: Text(item.name),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value == null) return;
                        chooseShop(
                          shops.firstWhere((item) => item.id == value),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(30),
                      gradient: LinearGradient(
                        colors: isLive
                            ? const [
                                Color(0xFF0B4A3B),
                                Color(0xFF0F8C6C),
                                Color(0xFF18B982),
                              ]
                            : const [
                                Color(0xFF0A1627),
                                Color(0xFF203A5C),
                              ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x1F0B1728),
                          blurRadius: 30,
                          offset: Offset(0, 16),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DarkPill(
                          isLive ? 'SHIFT LIVE' : 'SHIFT CLOSED',
                          icon: isLive
                              ? Icons.sensors_rounded
                              : Icons.lock_clock_outlined,
                        ),
                        const SizedBox(height: 18),
                        Text(
                          shop.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 27,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -.7,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          shop.location,
                          style: TextStyle(
                            color: Colors.white.withOpacity(.72),
                          ),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: BizColors.navy,
                            ),
                            onPressed: loadingShift || !canManageShifts
                                ? null
                                : isLive
                                    ? closeShift
                                    : openShift,
                            child: Text(
                              isLive
                                  ? 'Close shift & generate report'
                                  : 'Open shift',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  AppCard(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: BizColors.blue.withOpacity(.08),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(Icons.verified_user_outlined, color: BizColors.blue),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Your access', style: TextStyle(color: BizColors.navy, fontWeight: FontWeight.w900)),
                              const SizedBox(height: 3),
                              Text(
                                '${widget.profile.permissions.length} rights assigned by your business owner',
                                style: const TextStyle(color: BizColors.muted, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.shield_outlined, color: BizColors.emerald),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  const SectionTitle('Your workspace'),
                  const SizedBox(height: 10),
                  _WorkspaceAction(
                    icon: Icons.qr_code_scanner_rounded,
                    title: 'Scan product',
                    subtitle:
                        'Scan QR/barcode, record sale and reduce stock instantly',
                    accent: BizColors.blue,
                    enabled: isLive && canSell,
                    lockedReason: !canSell ? 'Not allowed by owner' : (!isLive ? 'Open a shift first' : null),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ScanProductScreen(
                          state: widget.state,
                          profile: widget.profile,
                          shop: shop,
                          shift: shift!,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _WorkspaceAction(
                    icon: Icons.inventory_2_outlined,
                    title: 'Shop stock',
                    subtitle: canAddProducts || canReceiveStock
                        ? 'View stock and perform only the stock actions you were assigned'
                        : 'View product names, prices and stock levels',
                    accent: BizColors.emerald,
                    enabled: canOpenStock,
                    lockedReason: canOpenStock ? null : 'Not allowed by owner',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ShopStockScreen(
                          state: widget.state,
                          profile: widget.profile,
                          shop: shop,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _WorkspaceAction(
                    icon: Icons.receipt_long_outlined,
                    title: 'Shift sales',
                    subtitle:
                        'Live sales, items sold and gross profit for this shift',
                    accent: Colors.orange,
                    enabled: isLive && canViewShiftSales,
                    lockedReason: !canViewShiftSales ? 'Not allowed by owner' : (!isLive ? 'Open a shift first' : null),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ShiftSalesScreen(
                          state: widget.state,
                          shop: shop,
                          shift: shift!,
                        ),
                      ),
                    ),
                  ),
                  if (!isLive) ...[
                    const SizedBox(height: 14),
                    const AppCard(
                      child: Row(
                        children: [
                          Icon(Icons.lock_outline_rounded, color: BizColors.muted),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Open a shift to unlock shift-based sales actions. Stock access follows the rights assigned by the owner.',
                              style: TextStyle(
                                color: BizColors.muted,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _WorkspaceAction extends StatelessWidget {
  const _WorkspaceAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.enabled,
    required this.onTap,
    this.lockedReason,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;
  final bool enabled;
  final VoidCallback onTap;
  final String? lockedReason;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : .48,
      child: AppCard(
        padding: EdgeInsets.zero,
        onTap: enabled ? onTap : null,
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          leading: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: accent.withOpacity(.10),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: accent),
          ),
          title: Text(
            title,
            style: const TextStyle(
              color: BizColors.navy,
              fontWeight: FontWeight.w900,
            ),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              !enabled && lockedReason != null ? '$subtitle • $lockedReason' : subtitle,
              style: TextStyle(
                color: !enabled && lockedReason != null ? const Color(0xFF9A5B19) : BizColors.muted,
                fontSize: 12,
              ),
            ),
          ),
          trailing: Icon(
            enabled ? Icons.arrow_forward_ios_rounded : Icons.lock_rounded,
            size: 16,
            color: enabled ? const Color(0xFF94A3B8) : BizColors.muted,
          ),
        ),
      ),
    );
  }
}
