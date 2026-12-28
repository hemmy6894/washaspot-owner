import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_controller.dart';
import '../../../app/app_strings.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/primary_button.dart';
import '../widgets/renewal_payment_sheet.dart';

class InvoiceDetailPage extends StatelessWidget {
  const InvoiceDetailPage({
    super.key,
    required this.invoiceNumber,
    required this.month,
    required this.amount,
    required this.isPaid,
    required this.status,
    required this.title,
  });

  final String invoiceNumber;
  final String month;
  final String amount;
  final bool isPaid;
  final String status;
  final String title;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: OwnerAppBar(title: title),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                strings.businessSubscriptionLabel(context),
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 22),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      title: Text(strings.text('invoice')),
                      trailing: Text(invoiceNumber),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      title: Text(strings.text('invoiceMonth')),
                      trailing: Text(month),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      title: Text(strings.text('amountDue')),
                      trailing: Text(amount),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      title: Text(strings.text('status')),
                      trailing: Text(status),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              if (!isPaid)
                PrimaryButton(
                  label: strings.text('renewSubscription'),
                  onPressed: () async {
                    final confirmed = await showModalBottomSheet<bool>(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => const RenewalPaymentSheet(),
                    );
                    if (confirmed == true && context.mounted) {
                      context.read<AppController>().refreshHomeAfterPayment();
                      Navigator.of(context).popUntil((route) => route.isFirst);
                    }
                  },
                ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  strings.text('invoiceReadOnly'),
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
