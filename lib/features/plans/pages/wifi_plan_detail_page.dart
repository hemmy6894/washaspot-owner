import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_controller.dart';
import '../../../app/app_strings.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/owner_bottom_navigation.dart';
import '../../../shared/widgets/primary_button.dart';
import '../plan_display.dart';
import 'edit_plan_sheet.dart';

class WiFiPlanDetailPage extends StatefulWidget {
  const WiFiPlanDetailPage({super.key, required this.planId, this.onChanged});
  final VoidCallback? onChanged;

  final String planId;

  @override
  State<WiFiPlanDetailPage> createState() => _WiFiPlanDetailPageState();
}

class _WiFiPlanDetailPageState extends State<WiFiPlanDetailPage> {
  late Future<OwnerWifiPlan> _plan;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _plan = context.read<WifiPlanRepository>().fetchPlan(widget.planId);
  }

  void _selectTab(int index) {
    final app = context.read<AppController>();
    Navigator.of(context).popUntil((route) => route.isFirst);
    app.requestTab(index);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return FutureBuilder<OwnerWifiPlan>(
      future: _plan,
      builder: (context, snapshot) {
        final plan = snapshot.data;
        return Scaffold(
          appBar: OwnerAppBar(
            title:
                plan?.detailTitle ?? plan?.name ?? strings.text('planDetails'),
            showDivider: true,
          ),
          bottomNavigationBar: OwnerBottomNavigation(
            selectedIndex: 2,
            hasAccess: context.watch<AppController>().hasSubscriptionAccess,
            onDestinationSelected: _selectTab,
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (snapshot.connectionState != ConnectionState.done)
                    const Expanded(
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (snapshot.hasError || plan == null) ...[
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          Text(
                            snapshot.error is OwnerRepositoryException
                                ? strings.text(
                                    (snapshot.error!
                                            as OwnerRepositoryException)
                                        .messageKey,
                                  )
                                : strings.text('planDetailsLoadFailed'),
                          ),
                          TextButton(
                            onPressed: () => setState(_load),
                            child: Text(strings.text('retry')),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    Text(
                      '${plan.siteName ?? strings.text('locationNotReported')} · ${strings.text(plan.enabled ? 'published' : 'inactiveStatus')}',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 18),
                    _DetailCard(
                      title: strings.text('availability'),
                      value: planAvailabilityLabel(strings, plan),
                    ),
                    const SizedBox(height: 12),
                    _DetailCard(
                      title: strings.text('validity'),
                      value: planValidityLabel(strings, plan),
                    ),
                    if (context.read<WifiPlanRepository>() is PlanEditor)
                      TextButton(
                        onPressed: () async {
                          final changed = await showModalBottomSheet<bool>(
                            context: context,
                            isScrollControlled: true,
                            builder: (_) => EditPlanSheet(plan: plan),
                          );
                          if (changed == true && mounted) {
                            widget.onChanged?.call();
                            setState(_load);
                          }
                        },
                        child: Text(strings.text('editWifiPlan')),
                      ),
                    const Spacer(),
                  ],
                  const Divider(height: 17),
                  PrimaryButton(
                    label: strings.text('backToPlans'),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({required this.title, required this.value});

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: double.infinity,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleSmall),
              const SizedBox(height: 3),
              Text(value, style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
