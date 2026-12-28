import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import 'invoice_detail_page.dart';

class InvoicesPage extends StatefulWidget {
  const InvoicesPage({super.key});

  @override
  State<InvoicesPage> createState() => _InvoicesPageState();
}

class _InvoicesPageState extends State<InvoicesPage> {
  late Future<List<OwnerInvoice>> _invoices;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _invoices = context.read<SubscriptionRepository>().fetchInvoices();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: OwnerAppBar(title: strings.text('ownerInvoices')),
      body: FutureBuilder<List<OwnerInvoice>>(
        future: _invoices,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _InvoicesState(
              message: strings.text('apiRequestFailed'),
              action: TextButton(
                onPressed: () => setState(_load),
                child: Text(strings.text('retry')),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final invoices = snapshot.data!;
          if (invoices.isEmpty) {
            return Center(child: Text(strings.text('noInvoices')));
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
            children: [
              Text(
                strings.text('ownerSubscriptionsOnly'),
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              for (final invoice in invoices)
                _InvoiceTile(
                  invoice: invoice,
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => InvoiceDetailPage(
                        invoiceNumber: invoice.invoiceId,
                        month: invoice.issuedAt == null
                            ? strings.text('notAvailable')
                            : MaterialLocalizations.of(
                                context,
                              ).formatMediumDate(invoice.issuedAt!.toLocal()),
                        amount: '${invoice.currency} ${invoice.amount}',
                        isPaid: invoice.status == 'CONFIRMED',
                        status: _statusLabel(strings, invoice.status),
                        title: strings.text('invoiceDetail'),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  String _statusLabel(AppStrings strings, String status) => switch (status) {
    'CONFIRMED' => strings.text('confirmed'),
    'FAILED' => strings.text('failed'),
    'RECONCILIATION_REQUIRED' => strings.text('paymentUnverified'),
    _ => strings.text('unpaid'),
  };
}

class _InvoiceTile extends StatelessWidget {
  const _InvoiceTile({required this.invoice, required this.onTap});

  final OwnerInvoice invoice;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: Icon(
        invoice.status == 'CONFIRMED'
            ? Icons.receipt_long_outlined
            : Icons.receipt_long_rounded,
      ),
      title: Text(invoice.invoiceId),
      subtitle: Text(
        '${invoice.currency} ${invoice.amount} · ${invoice.status}',
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    ),
  );
}

class _InvoicesState extends StatelessWidget {
  const _InvoicesState({required this.message, required this.action});

  final String message;
  final Widget action;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [Text(message), const SizedBox(height: 12), action],
    ),
  );
}
