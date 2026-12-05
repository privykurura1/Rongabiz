import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models.dart';

Future<void> showAddEntrySheet(
  BuildContext context,
  AppState state, {
  EntryType initialType = EntryType.sale,
}) async {
  final formKey = GlobalKey<FormState>();
  var type = initialType;
  var paid = true;
  final amountController = TextEditingController();
  final noteController = TextEditingController();
  final customerController = TextEditingController();

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (context, setSheetState) {
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              0,
              20,
              MediaQuery.of(context).viewInsets.bottom + 24,
            ),
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      type == EntryType.sale ? 'Record sale' : 'Add expense',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                    const SizedBox(height: 16),
                    SegmentedButton<EntryType>(
                      segments: const [
                        ButtonSegment(
                          value: EntryType.sale,
                          label: Text('Sale'),
                          icon: Icon(Icons.trending_up_rounded),
                        ),
                        ButtonSegment(
                          value: EntryType.expense,
                          label: Text('Expense'),
                          icon: Icon(Icons.trending_down_rounded),
                        ),
                      ],
                      selected: {type},
                      onSelectionChanged: (selection) =>
                          setSheetState(() => type = selection.first),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: amountController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Amount (USD)',
                        prefixText: '\$ ',
                      ),
                      validator: (value) {
                        final parsed = double.tryParse(value ?? '');
                        if (parsed == null || parsed <= 0) {
                          return 'Enter a valid amount';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: noteController,
                      decoration: InputDecoration(
                        labelText: type == EntryType.sale
                            ? 'What did you sell?'
                            : 'What was the expense?',
                      ),
                      validator: (value) => (value ?? '').trim().isEmpty
                          ? 'Add a short description'
                          : null,
                    ),
                    if (type == EntryType.sale) ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: customerController,
                        decoration: const InputDecoration(
                          labelText: 'Customer (optional)',
                        ),
                      ),
                      const SizedBox(height: 6),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Customer has paid',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: const Text(
                          'Turn off to track this amount as outstanding.',
                        ),
                        value: paid,
                        onChanged: (value) =>
                            setSheetState(() => paid = value),
                      ),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () async {
                          if (!formKey.currentState!.validate()) return;
                          await state.addEntry(
                            ActivityEntry(
                              id: DateTime.now()
                                  .microsecondsSinceEpoch
                                  .toString(),
                              type: type,
                              amount: double.parse(amountController.text),
                              note: noteController.text.trim(),
                              createdAt: DateTime.now(),
                              customer: customerController.text.trim(),
                              paid: type == EntryType.expense ? true : paid,
                            ),
                          );
                          if (sheetContext.mounted) {
                            Navigator.of(sheetContext).pop();
                          }
                        },
                        child: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 14),
                          child: Text('Save'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}
