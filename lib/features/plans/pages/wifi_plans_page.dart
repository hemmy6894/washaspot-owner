import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../shared/widgets/brand_header.dart';
import '../../../shared/widgets/primary_button.dart';
import 'bandwidth_profile_page.dart';
import 'create_wifi_plan_page.dart';
import 'voucher_batches_page.dart';
import 'wifi_plan_detail_page.dart';

class WiFiPlansPage extends StatelessWidget {
  const WiFiPlansPage({super.key});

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
          Text(strings.text('plans'), style: theme.textTheme.headlineMedium),
          const SizedBox(height: 4),
          Text(strings.text('customerPassesNotOwnerSubscription'), style: theme.textTheme.bodySmall),
          const SizedBox(height: 16),
          _PlanTile(title: strings.text('twelveHourPass'), subtitle: '${strings.text('voucher')} · ${strings.text('standardBandwidth')}', onTap: () => Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: (_) => const WiFiPlanDetailPage(planName: '12-hour Wi-Fi', duration: '12 hours', price: 'TZS 2,000')))),
          _PlanTile(title: strings.text('twentyFourHourPass'), subtitle: '${strings.text('voucherOrOnlinePayment')} · ${strings.text('standardBandwidth')}', onTap: () => Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: (_) => const WiFiPlanDetailPage(planName: '24-hour Wi-Fi', duration: '24 hours', price: 'TZS 3,000')))),
          const SizedBox(height: 12),
          PrimaryButton(label: strings.text('createPlan'), icon: Icons.add_rounded, onPressed: () => Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: (_) => const CreateWiFiPlanPage()))),
          const SizedBox(height: 6),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: (_) => const BandwidthProfilePage())),
            icon: const Icon(Icons.speed_rounded),
            label: Text(strings.text('manageBandwidthProfiles')),
          ),
          const SizedBox(height: 6),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: (_) => const VoucherBatchesPage())),
            icon: const Icon(Icons.confirmation_number_outlined),
            label: Text(strings.text('voucherBatches')),
          ),
        ],
      ),
    );
  }
}

class _PlanTile extends StatelessWidget {
  const _PlanTile({required this.title, required this.subtitle, required this.onTap});
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(leading: const Icon(Icons.wifi_rounded), title: Text(title), subtitle: Text(subtitle), trailing: const Icon(Icons.chevron_right_rounded), onTap: onTap),
      );
}
