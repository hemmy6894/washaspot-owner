import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import 'invoice_detail_page.dart';

class InvoicesPage extends StatelessWidget {
  const InvoicesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: OwnerAppBar(title: strings.text('ownerInvoices')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
        children: [
          Text(strings.text('ownerSubscriptionsOnly'), style: theme.textTheme.bodySmall),
          const SizedBox(height: 12),
          _InvoiceTile(
            number: 'WS-024',
            month: strings.text('decemberInvoice'),
            amount: strings.text('subscriptionAmount'),
            status: strings.text('confirmed'),
            isPaid: true,
          ),
          _InvoiceTile(
            number: 'WS-025',
            month: strings.text('januaryInvoice'),
            amount: strings.text('subscriptionAmount'),
            status: strings.text('unpaid'),
            isPaid: false,
          ),
        ],
      ),
    );
  }
}

class _InvoiceTile extends StatelessWidget {
  const _InvoiceTile({
    required this.number,
    required this.month,
    required this.amount,
    required this.status,
    required this.isPaid,
  });

  final String number;
  final String month;
  final String amount;
  final String status;
  final bool isPaid;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Card(
      child: ListTile(
        leading: Icon(isPaid ? Icons.receipt_long_outlined : Icons.receipt_long_rounded),
        title: Text('$number · $month'),
        subtitle: Text('$amount · $status'),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => Navigator.of(context).push<void>(
          MaterialPageRoute<void>(
            builder: (_) => InvoiceDetailPage(
              invoiceNumber: number,
              month: month,
              amount: amount,
              isPaid: isPaid,
              status: status,
              title: strings.text('invoiceDetail'),
            ),
          ),
        ),
      ),
    );
  }
}
