import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../shared/widgets/brand_header.dart';
import '../../../shared/widgets/primary_button.dart';
import 'agents_page.dart';
import 'guest_payment_activity_page.dart';
import 'reports_page.dart';

class SalesPage extends StatelessWidget {
  const SalesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
        children: [
          const BrandHeader(),
          const SizedBox(height: 20),
          Text(strings.text('sales'), style: theme.textTheme.headlineMedium),
          const SizedBox(height: 4),
          Text(strings.text('confirmedSales'), style: theme.textTheme.bodySmall),
          const SizedBox(height: 15),
          Card(child: ListTile(leading: const Icon(Icons.check_circle_outline_rounded), title: Text(strings.text('siteMikocheni')), subtitle: Text(strings.text('published12HourSale')))),
          Card(child: ListTile(leading: const Icon(Icons.check_circle_outline_rounded), title: Text(strings.text('siteSinza')), subtitle: Text(strings.text('published24HourSale')))),
          const SizedBox(height: 12),
          PrimaryButton(label: strings.text('paymentActivity'), onPressed: () => Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: (_) => const GuestPaymentActivityPage()))),
          const SizedBox(height: 8),
          OutlinedButton.icon(onPressed: () => Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: (_) => const ReportsPage())), icon: const Icon(Icons.summarize_outlined), label: Text(strings.text('reportsAndExports'))),
          OutlinedButton.icon(onPressed: () => Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: (_) => const AgentsPage())), icon: const Icon(Icons.groups_2_outlined), label: Text(strings.text('resellersAndAgents'))),
        ],
      ),
    );
  }
}
