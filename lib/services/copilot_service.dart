import '../app_state.dart';
import '../demo_data.dart';
import '../models.dart';

class CopilotService {
  String reply(String prompt, AppState state) {
    final text = prompt.toLowerCase().trim();

    if (text.contains('who owes') ||
        text.contains('owed') ||
        text.contains('debt')) {
      final unpaid = state.entries
          .where((entry) => entry.type == EntryType.sale && !entry.paid)
          .toList();

      if (unpaid.isEmpty) {
        return 'You currently have no unpaid sales recorded. Record a sale as unpaid and I will include it in debtor tracking.';
      }

      final names = unpaid
          .map((entry) =>
              '${entry.customer.isEmpty ? 'Unnamed customer' : entry.customer}: \$${entry.amount.toStringAsFixed(2)}')
          .join('\n');
      return 'Outstanding customers:\n$names\n\nTotal outstanding: \$${state.outstanding.toStringAsFixed(2)}.';
    }

    if (text.contains('supplier') ||
        text.contains('source') ||
        text.contains('find me')) {
      final keywords = text
          .split(RegExp(r'\s+'))
          .where((word) => word.length > 4)
          .toList();

      final matches = [
        ...state.suppliers.where((s) => s.isNetwork),
        ...DemoData.networkSuppliers,
      ].where((supplier) {
        final haystack =
            '${supplier.name} ${supplier.products} ${supplier.location} ${supplier.deliveryArea}'
                .toLowerCase();
        return keywords.any(haystack.contains);
      }).take(3).toList();

      if (matches.isEmpty) {
        return 'I could not find a close supplier match in the current demo network. Post an RFQ so nearby suppliers can quote instead.';
      }

      return 'Best matches in the current network:\n${matches.map((s) => '• ${s.name} — ${s.location} — ${s.products}').join('\n')}\n\nYou can also post an RFQ to compare prices.';
    }

    if (text.contains('sold') || text.contains('sale')) {
      final numbers = RegExp(r'(\d+(?:\.\d+)?)')
          .allMatches(text)
          .map((match) => double.tryParse(match.group(1)!) ?? 0)
          .toList();

      if (numbers.length >= 2) {
        final quantity = numbers[0];
        final unitPrice = numbers[1];
        final revenue = quantity * unitPrice;
        double spend = 0;
        if (text.contains('spent') && numbers.length >= 3) {
          spend = numbers[2];
        }
        final profit = revenue - spend;
        return 'Estimated revenue: \$${revenue.toStringAsFixed(2)}'
            '${spend > 0 ? '\nExpenses mentioned: \$${spend.toStringAsFixed(2)}\nEstimated profit: \$${profit.toStringAsFixed(2)}' : ''}'
            '\n\nUse Record sale on the Home screen to save it to your business ledger.';
      }
    }

    if (text.contains('today') ||
        text.contains('brief') ||
        text.contains('profit')) {
      return 'Today your recorded revenue is \$${state.todayRevenue.toStringAsFixed(2)}, expenses are \$${state.todayExpenses.toStringAsFixed(2)}, and estimated profit is \$${state.todayProfit.toStringAsFixed(2)}. Outstanding customer payments are \$${state.outstanding.toStringAsFixed(2)}.';
    }

    return 'I can help you understand sales, profit, unpaid customers, suppliers and sourcing. Try:\n\n“Who owes me money?”\n“Find me a packaging supplier near Chitungwiza.”\n“I sold 6 items at \$25 each and spent \$30.”';
  }
}
