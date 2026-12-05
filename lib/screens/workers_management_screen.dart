import 'package:flutter/material.dart';

import '../account_models.dart';
import '../app_state.dart';
import '../widgets/app_widgets.dart';

class _PermissionSpec {
  const _PermissionSpec(this.id, this.title, this.subtitle, this.icon, this.color);
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
}

const _permissionSpecs = <_PermissionSpec>[
  _PermissionSpec(
    WorkerPermission.viewProducts,
    'View products & stock',
    'See product names, prices and current stock levels.',
    Icons.inventory_2_outlined,
    BizColors.blue,
  ),
  _PermissionSpec(
    WorkerPermission.sellProducts,
    'Sell products',
    'Scan products, record sales and reduce stock.',
    Icons.point_of_sale_rounded,
    Color(0xFF7C3AED),
  ),
  _PermissionSpec(
    WorkerPermission.addProducts,
    'Add new products',
    'Create products that do not yet exist in the system.',
    Icons.add_box_outlined,
    Color(0xFFEA580C),
  ),
  _PermissionSpec(
    WorkerPermission.receiveStock,
    'Receive stock',
    'Increase quantities for products already in the shop.',
    Icons.move_to_inbox_outlined,
    BizColors.emerald,
  ),
  _PermissionSpec(
    WorkerPermission.viewShiftSales,
    'View shift sales',
    'See sales, items sold and gross profit for the shift.',
    Icons.receipt_long_outlined,
    Color(0xFFD97706),
  ),
  _PermissionSpec(
    WorkerPermission.manageShifts,
    'Open & close shifts',
    'Start work sessions and generate end-of-shift reports.',
    Icons.schedule_rounded,
    Color(0xFF0891B2),
  ),
];

class WorkersManagementScreen extends StatelessWidget {
  const WorkersManagementScreen({
    super.key,
    required this.state,
    required this.businessId,
  });

  final AppState state;
  final String businessId;

  Future<void> _showWorkerEditor(
    BuildContext context,
    List<Shop> shops, {
    UserProfile? worker,
  }) async {
    if (shops.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Create a shop first.')),
      );
      return;
    }

    final editing = worker != null;
    final formKey = GlobalKey<FormState>();
    final name = TextEditingController(text: worker?.name ?? '');
    final email = TextEditingController(text: worker?.email ?? '');
    final password = TextEditingController();
    var role = worker?.role ?? 'cashier';
    final selectedShopIds = <String>{
      ...(worker?.shopIds ?? <String>[shops.first.id]),
    };
    final permissions = <String>{
      ...(worker?.permissions ?? WorkerPermission.defaultsForRole(role)),
    };
    bool loading = false;

    void applyRolePreset(String nextRole) {
      role = nextRole;
      permissions
        ..clear()
        ..addAll(WorkerPermission.defaultsForRole(nextRole));
    }

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 28),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560, maxHeight: 760),
                child: Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(22, 22, 18, 20),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFF0A1830), Color(0xFF155E75), Color(0xFF0F766E)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(.13),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Icon(
                              editing ? Icons.manage_accounts_rounded : Icons.person_add_alt_1_rounded,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  editing ? 'Worker access' : 'Create worker',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -.5,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  editing
                                      ? 'Decide exactly what ${worker.name} can do.'
                                      : 'Assign shops and only the permissions this person needs.',
                                  style: TextStyle(color: Colors.white.withOpacity(.75), fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: loading ? null : () => Navigator.of(dialogContext).pop(),
                            icon: const Icon(Icons.close_rounded, color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Form(
                        key: formKey,
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
                          children: [
                            if (!editing) ...[
                              Row(
                                children: [
                                  Expanded(
                                    child: TextFormField(
                                      controller: name,
                                      textCapitalization: TextCapitalization.words,
                                      decoration: const InputDecoration(
                                        labelText: 'Worker name',
                                        prefixIcon: Icon(Icons.person_outline_rounded),
                                      ),
                                      validator: (value) => (value ?? '').trim().isEmpty ? 'Required' : null,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              TextFormField(
                                controller: email,
                                keyboardType: TextInputType.emailAddress,
                                decoration: const InputDecoration(
                                  labelText: 'Login email',
                                  prefixIcon: Icon(Icons.alternate_email_rounded),
                                ),
                                validator: (value) => !(value ?? '').contains('@') ? 'Enter a valid email' : null,
                              ),
                              const SizedBox(height: 10),
                              TextFormField(
                                controller: password,
                                obscureText: true,
                                decoration: const InputDecoration(
                                  labelText: 'Temporary password',
                                  prefixIcon: Icon(Icons.key_rounded),
                                ),
                                validator: (value) => (value ?? '').length < 6 ? 'At least 6 characters' : null,
                              ),
                              const SizedBox(height: 18),
                            ],
                            const _FormSectionLabel('ROLE TEMPLATE', 'Start with a role, then fine-tune individual rights.'),
                            const SizedBox(height: 10),
                            SegmentedButton<String>(
                              segments: const [
                                ButtonSegment(value: 'cashier', icon: Icon(Icons.point_of_sale_outlined), label: Text('Cashier')),
                                ButtonSegment(value: 'manager', icon: Icon(Icons.supervisor_account_outlined), label: Text('Manager')),
                              ],
                              selected: {role},
                              onSelectionChanged: (value) {
                                setDialogState(() => applyRolePreset(value.first));
                              },
                            ),
                            const SizedBox(height: 22),
                            const _FormSectionLabel('SHOP ACCESS', 'Choose where this worker can operate.'),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: shops.map((shop) {
                                final selected = selectedShopIds.contains(shop.id);
                                return FilterChip(
                                  selected: selected,
                                  avatar: Icon(Icons.storefront_outlined, size: 17, color: selected ? BizColors.blue : BizColors.muted),
                                  label: Text(shop.name),
                                  onSelected: (value) {
                                    setDialogState(() {
                                      value ? selectedShopIds.add(shop.id) : selectedShopIds.remove(shop.id);
                                    });
                                  },
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 22),
                            const _FormSectionLabel('ACCESS RIGHTS', 'Least-privilege by design. Turn on only what this worker needs.'),
                            const SizedBox(height: 10),
                            ..._permissionSpecs.map((spec) {
                              final enabled = permissions.contains(spec.id);
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 9),
                                child: _PermissionToggle(
                                  spec: spec,
                                  enabled: enabled,
                                  onChanged: (value) {
                                    setDialogState(() {
                                      if (value) {
                                        permissions.add(spec.id);
                                        if (spec.id == WorkerPermission.sellProducts ||
                                            spec.id == WorkerPermission.addProducts ||
                                            spec.id == WorkerPermission.receiveStock) {
                                          permissions.add(WorkerPermission.viewProducts);
                                        }
                                        if (spec.id == WorkerPermission.sellProducts) {
                                          permissions.add(WorkerPermission.manageShifts);
                                        }
                                      } else {
                                        permissions.remove(spec.id);
                                        if (spec.id == WorkerPermission.viewProducts) {
                                          permissions.remove(WorkerPermission.sellProducts);
                                          permissions.remove(WorkerPermission.addProducts);
                                          permissions.remove(WorkerPermission.receiveStock);
                                        }
                                        if (spec.id == WorkerPermission.manageShifts) {
                                          permissions.remove(WorkerPermission.sellProducts);
                                        }
                                      }
                                    });
                                  },
                                ),
                              );
                            }),
                            const SizedBox(height: 8),
                          ],
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
                      decoration: const BoxDecoration(
                        color: Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
                      ),
                      child: SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: loading
                              ? null
                              : () async {
                                  if (!formKey.currentState!.validate()) return;
                                  if (selectedShopIds.isEmpty) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Assign at least one shop.')),
                                    );
                                    return;
                                  }
                                  setDialogState(() => loading = true);
                                  try {
                                    if (editing) {
                                      await state.firebase.updateWorkerAccess(
                                        workerUid: worker.uid,
                                        role: role,
                                        shopIds: selectedShopIds.toList(),
                                        permissions: permissions.toList(),
                                      );
                                    } else {
                                      await state.firebase.createWorkerAccount(
                                        name: name.text,
                                        email: email.text,
                                        temporaryPassword: password.text,
                                        role: role,
                                        shopIds: selectedShopIds.toList(),
                                        permissions: permissions.toList(),
                                      );
                                    }
                                    if (dialogContext.mounted) Navigator.of(dialogContext).pop();
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text(editing ? 'Access rights updated.' : '${name.text.trim()} account created.')),
                                      );
                                    }
                                  } catch (e) {
                                    setDialogState(() => loading = false);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text('Could not save worker: $e')),
                                      );
                                    }
                                  }
                                },
                          icon: loading
                              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                              : Icon(editing ? Icons.verified_user_outlined : Icons.person_add_alt_1_rounded),
                          label: Text(editing ? 'Save access rights' : 'Create worker account'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Shop>>(
      stream: state.firebase.shopsStream(businessId),
      builder: (context, shopSnapshot) {
        final shops = shopSnapshot.data ?? const <Shop>[];
        return Scaffold(
          body: AppBackground(
            child: SafeArea(
              child: StreamBuilder<List<UserProfile>>(
                stream: state.firebase.workersStream(businessId),
                builder: (context, snapshot) {
                  final workers = snapshot.data ?? const <UserProfile>[];
                  final activeCount = workers.where((w) => w.active).length;
                  return CustomScrollView(
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  IconButton.filledTonal(
                                    onPressed: () => Navigator.of(context).pop(),
                                    icon: const Icon(Icons.arrow_back_rounded),
                                  ),
                                  const SizedBox(width: 10),
                                  const Expanded(
                                    child: Text('Team & access', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900, color: BizColors.navy, letterSpacing: -.7)),
                                  ),
                                  FilledButton.icon(
                                    onPressed: () => _showWorkerEditor(context, shops),
                                    icon: const Icon(Icons.add_rounded),
                                    label: const Text('Worker'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 18),
                              PremiumHero(
                                eyebrow: 'ROLE-BASED ACCESS',
                                title: 'Right person.\nRight access.',
                                subtitle: 'Protect stock, sales and shop data by giving every worker only the actions needed for their job.',
                                icon: Icons.admin_panel_settings_rounded,
                                action: Row(
                                  children: [
                                    _HeroStat(value: '${workers.length}', label: 'workers'),
                                    const SizedBox(width: 12),
                                    _HeroStat(value: '$activeCount', label: 'active'),
                                    const SizedBox(width: 12),
                                    _HeroStat(value: '${shops.length}', label: 'shops'),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 22),
                              const SectionTitle('Your team'),
                              const SizedBox(height: 6),
                              const Text('Tap Access to change shops, role and individual permissions.', style: TextStyle(color: BizColors.muted, fontSize: 12)),
                            ],
                          ),
                        ),
                      ),
                      if (workers.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: AppCard(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.group_add_outlined, size: 52, color: BizColors.blue),
                                    const SizedBox(height: 14),
                                    const Text('Build your shop team', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
                                    const SizedBox(height: 7),
                                    const Text('Create a login, assign shops, then choose exactly what the worker is allowed to do.', textAlign: TextAlign.center, style: TextStyle(color: BizColors.muted, height: 1.45)),
                                    const SizedBox(height: 16),
                                    FilledButton.icon(
                                      onPressed: () => _showWorkerEditor(context, shops),
                                      icon: const Icon(Icons.person_add_alt_1_rounded),
                                      label: const Text('Create first worker'),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(18, 8, 18, 30),
                          sliver: SliverList.separated(
                            itemCount: workers.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final worker = workers[index];
                              final assignedNames = shops.where((s) => worker.shopIds.contains(s.id)).map((s) => s.name).join(', ');
                              return _WorkerCard(
                                worker: worker,
                                assignedNames: assignedNames,
                                onEdit: () => _showWorkerEditor(context, shops, worker: worker),
                                onToggle: (value) async {
                                  try {
                                    await state.firebase.setWorkerActive(workerUid: worker.uid, active: value);
                                  } catch (e) {
                                    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not update worker: $e')));
                                  }
                                },
                              );
                            },
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FormSectionLabel extends StatelessWidget {
  const _FormSectionLabel(this.title, this.subtitle);
  final String title;
  final String subtitle;
  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: BizColors.navy, fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: .8)),
          const SizedBox(height: 3),
          Text(subtitle, style: const TextStyle(color: BizColors.muted, fontSize: 11, height: 1.35)),
        ],
      );
}

class _PermissionToggle extends StatelessWidget {
  const _PermissionToggle({required this.spec, required this.enabled, required this.onChanged});
  final _PermissionSpec spec;
  final bool enabled;
  final ValueChanged<bool> onChanged;
  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: enabled ? spec.color.withOpacity(.065) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: enabled ? spec.color.withOpacity(.25) : BizColors.line),
      ),
      child: SwitchListTile.adaptive(
        value: enabled,
        onChanged: onChanged,
        secondary: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(color: spec.color.withOpacity(.10), borderRadius: BorderRadius.circular(14)),
          child: Icon(spec.icon, color: spec.color, size: 21),
        ),
        title: Text(spec.title, style: const TextStyle(color: BizColors.navy, fontWeight: FontWeight.w900, fontSize: 13)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Text(spec.subtitle, style: const TextStyle(color: BizColors.muted, fontSize: 11, height: 1.35)),
        ),
      ),
    );
  }
}

class _WorkerCard extends StatelessWidget {
  const _WorkerCard({required this.worker, required this.assignedNames, required this.onEdit, required this.onToggle});
  final UserProfile worker;
  final String assignedNames;
  final VoidCallback onEdit;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    final permissionCount = worker.permissions.length;
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  gradient: worker.active
                      ? const LinearGradient(colors: [Color(0xFFE8F0FF), Color(0xFFE7FAF4)])
                      : const LinearGradient(colors: [Color(0xFFF1F5F9), Color(0xFFFFEEEE)]),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(worker.isManager ? Icons.supervisor_account_rounded : Icons.point_of_sale_rounded, color: worker.active ? BizColors.blue : BizColors.muted),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(worker.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: BizColors.navy)),
                    const SizedBox(height: 3),
                    Text(worker.email, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: BizColors.muted, fontSize: 11)),
                  ],
                ),
              ),
              Switch.adaptive(value: worker.active, onChanged: onToggle),
            ],
          ),
          const SizedBox(height: 13),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              Pill(worker.role.toUpperCase(), icon: worker.isManager ? Icons.badge_outlined : Icons.point_of_sale_outlined, color: BizColors.emerald),
              Pill(assignedNames.isEmpty ? 'No shop' : assignedNames, icon: Icons.storefront_outlined),
              Pill('$permissionCount rights', icon: Icons.verified_user_outlined, color: const Color(0xFF7C3AED)),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onEdit,
              icon: const Icon(Icons.tune_rounded),
              label: const Text('Access & permissions'),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.value, required this.label});
  final String value;
  final String label;
  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(color: Colors.white.withOpacity(.09), borderRadius: BorderRadius.circular(16)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
              Text(label, style: TextStyle(color: Colors.white.withOpacity(.68), fontSize: 10)),
            ],
          ),
        ),
      );
}
