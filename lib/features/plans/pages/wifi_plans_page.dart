import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_controller.dart';
import '../../../app/app_strings.dart';
import '../../../app/washaspot_theme.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/brand_header.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/secondary_text_button.dart';
import '../plan_display.dart';
import 'bandwidth_profile_page.dart';
import 'create_wifi_plan_page.dart';
import 'wifi_plan_detail_page.dart';
import 'voucher_batches_page.dart';

class WiFiPlansPage extends StatefulWidget {
  const WiFiPlansPage({super.key, this.siteId});
  final String? siteId;

  @override
  State<WiFiPlansPage> createState() => _WiFiPlansPageState();
}

class _WiFiPlansPageState extends State<WiFiPlansPage> {
  late Future<List<OwnerWifiPlan>> _plans;

  @override
  void initState() {
    super.initState();
    _loadPlans();
  }

  void _loadPlans() {
    _plans = context.read<WifiPlanRepository>().fetchPlans();
  }

  Future<void> _createPlan() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => CreateWiFiPlanPage(siteId: widget.siteId),
      ),
    );
    if (created == true && mounted) setState(_loadPlans);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final initials = context.watch<AppController>().owner?.initials ?? '';
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BrandHeader(
              trailing: CircleAvatar(
                radius: 19,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
                child: Text(
                  initials,
                  style: TextStyle(color: context.ownerColors.accent),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              strings.text('wifiPlansTitle'),
              style: theme.textTheme.headlineMedium,
            ),
            const SizedBox(height: 3),
            Text(
              strings.text('customerPassesNotOwnerSubscription'),
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 26),
            Expanded(
              child: FutureBuilder<List<OwnerWifiPlan>>(
                future: _plans,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    final error = snapshot.error;
                    final message = error is OwnerRepositoryException
                        ? strings.text(error.messageKey)
                        : strings.text('apiRequestFailed');
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Card(child: ListTile(title: Text(message))),
                        TextButton(
                          onPressed: () => setState(_loadPlans),
                          child: Text(strings.text('retry')),
                        ),
                      ],
                    );
                  }
                  final plans = (snapshot.data ?? const <OwnerWifiPlan>[])
                      .where(
                        (p) =>
                            widget.siteId == null || p.siteId == widget.siteId,
                      )
                      .toList();
                  if (plans.isEmpty) {
                    return Card(
                      child: ListTile(title: Text(strings.text('noPlansYet'))),
                    );
                  }
                  return ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      Card(
                        child: Column(
                          children: [
                            for (
                              var index = 0;
                              index < plans.length;
                              index++
                            ) ...[
                              if (index > 0)
                                const Divider(
                                  height: 1,
                                  indent: 16,
                                  endIndent: 16,
                                ),
                              _PlanRow(
                                plan: plans[index],
                                strings: strings,
                                onTap: () => Navigator.of(context).push<void>(
                                  MaterialPageRoute<void>(
                                    builder: (_) => WiFiPlanDetailPage(
                                      planId: plans[index].planId,
                                      onChanged: () {
                                        if (mounted) setState(_loadPlans);
                                      },
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            const Divider(height: 17),
            PrimaryButton(
              label: strings.text('createPlan'),
              onPressed: _createPlan,
            ),
            const SizedBox(height: 5),
            SecondaryTextButton(
              label: strings.text('manageBandwidthProfiles'),
              foregroundColor: context.ownerColors.accent,
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => const BandwidthProfilePage(),
                ),
              ),
            ),
            SecondaryTextButton(
              label: strings.text('voucherBatches'),
              foregroundColor: context.ownerColors.accent,
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => VoucherBatchesPage(siteId: widget.siteId),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlanRow extends StatelessWidget {
  const _PlanRow({
    required this.plan,
    required this.strings,
    required this.onTap,
  });

  final OwnerWifiPlan plan;
  final AppStrings strings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 11, 10, 11),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(plan.name, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 3),
                  Text(
                    withPlanDuration(
                      strings,
                      plan,
                      planAvailabilityLabel(strings, plan),
                    ),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right_rounded, size: 20),
          ],
        ),
      ),
    );
  }
}
