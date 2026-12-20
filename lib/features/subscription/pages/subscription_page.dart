import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../app/washaspot_theme.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/secondary_text_button.dart';
import 'invoices_page.dart';
import '../widgets/renewal_payment_sheet.dart';

class SubscriptionPage extends StatelessWidget {
  const SubscriptionPage({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: OwnerAppBar(title: strings.text('subscription')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
        children: [
          Text(
            strings.text('businessSubscription'),
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 14),
          NoticeCard(
            title:
                '${strings.text('monthlyPlan')} · ${strings.text('subscriptionAmount')}',
            message: strings.text('subscriptionActive'),
            color: context.ownerColors.success,
            surface: context.ownerColors.successSurface,
            icon: Icons.verified_outlined,
          ),
          const SizedBox(height: 11),
          Card(
            child: ListTile(
              leading: const Icon(Icons.space_dashboard_outlined),
              title: Text(strings.text('planLimits')),
              subtitle: Text(strings.text('monthlyPlan')),
            ),
          ),
          const SizedBox(height: 11),
          Card(
            child: ListTile(
              leading: const Icon(Icons.receipt_long_outlined),
              title: Text(strings.text('invoice')),
              subtitle: Text('WS-024 · ${strings.text('invoiceConfirmed')}'),
            ),
          ),
          const SizedBox(height: 18),
          PrimaryButton(
            label: strings.text('viewInvoices'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const InvoicesPage()),
            ),
          ),
          const SizedBox(height: 8),
          SecondaryTextButton(
            label: strings.text('renewSubscription'),
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              builder: (_) => const RenewalPaymentSheet(),
            ),
          ),
        ],
      ),
    );
  }
}
