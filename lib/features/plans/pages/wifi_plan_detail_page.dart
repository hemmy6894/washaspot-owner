import '../plan_layout.dart';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/data/owner_repositories.dart';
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

  @override
  Widget build(BuildContext context) {
    final u = PlanLayout(context);
    return FutureBuilder<OwnerWifiPlan>(
      future: _plan,
      builder: (context, snap) {
        final p = snap.data;
        final title = u.l('Plan details', 'Maelezo ya kifurushi');
        if (snap.connectionState != ConnectionState.done) {
          return u.page(title, [u.waiting()]);
        }
        if (p == null || p.planId != widget.planId) {
          return u.page(title, [
            u.error(snap.error, retryAction: () => setState(_load)),
          ]);
        }
        return u.page(
          title,
          u.summary(
            location: p.siteName ?? u.strings.text('locationNotReported'),
            wifi: p.guestWifiName,
            name: p.name,
            amount: u.price(p),
            period: u.period(p.durationSeconds, p.name),
            seconds: p.durationSeconds,
            enabled: p.enabled,
            speed: p.bandwidthProfileName == 'Standard'
                ? u.l('Standard', 'Kawaida')
                : p.bandwidthProfileName,
          ),
          actions: [
            if (context.read<WifiPlanRepository>() is PlanEditor)
              u.primary(
                u.edit,
                ic: Icons.edit_outlined,
                onPressed: () async {
                  final changed = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(builder: (_) => EditPlanSheet(plan: p)),
                  );
                  if (changed == true && mounted) {
                    widget.onChanged?.call();
                    setState(_load);
                  }
                },
              ),
            u.secondary(u.home, onPressed: () => Navigator.pop(context)),
          ],
        );
      },
    );
  }
}
