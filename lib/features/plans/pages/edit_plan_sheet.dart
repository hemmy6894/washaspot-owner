import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/primary_button.dart';
import '../plan_duration.dart';

class EditPlanSheet extends StatefulWidget {
  const EditPlanSheet({super.key, required this.plan});
  final OwnerWifiPlan plan;
  @override
  State<EditPlanSheet> createState() => _EditPlanSheetState();
}

class _EditPlanSheetState extends State<EditPlanSheet> {
  late final name = TextEditingController(text: widget.plan.name);
  late final amount = TextEditingController(
    text: widget.plan.priceAmount.toString(),
  );
  late PlanDuration duration = PlanDuration.fromSeconds(
    widget.plan.durationSeconds,
    name: widget.plan.name,
  );
  late bool automaticName = duration.matchesName(widget.plan.name);
  late bool active = widget.plan.enabled;
  late String profile = widget.plan.bandwidthProfileId ?? '';
  late Future<List<OwnerBandwidthProfile>> speeds;
  bool saving = false;
  String? error;

  @override
  void initState() {
    super.initState();
    speeds = context.read<BandwidthRepository>().fetchBandwidthProfiles();
  }

  @override
  void dispose() {
    name.dispose();
    amount.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (saving || !duration.isValid) return;
    final value = int.tryParse(amount.text);
    final length = duration.seconds;
    if (name.text.trim().isEmpty ||
        value == null ||
        value < 0 ||
        value > 100000000 ||
        name.text.trim().length > 120) {
      setState(() => error = 'planDetailsRequired');
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final plan = await (context.read<WifiPlanRepository>() as PlanEditor)
          .editPlan(widget.plan.planId, {
            'name': name.text.trim(),
            'price_amount': value,
            'duration_seconds': length,
            'enabled': active,
            'bandwidth_profile_id': profile.isEmpty ? null : profile,
          });
      if (!mounted) return;
      if (plan.siteId != widget.plan.siteId ||
          plan.planId != widget.plan.planId ||
          plan.enabled != active ||
          plan.priceAmount != value ||
          plan.durationSeconds != length ||
          plan.name != name.text.trim() ||
          (plan.bandwidthProfileId ?? '') != profile) {
        setState(() => error = 'invalidApiResponse');
        return;
      }
      Navigator.pop(context, true);
    } on OwnerRepositoryException catch (e) {
      if (mounted) setState(() => error = e.messageKey);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.text('editWifiPlan'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Text(widget.plan.siteName ?? s.text('locationNotReported')),
            const SizedBox(height: 16),
            TextField(
              controller: name,
              onChanged: (_) => automaticName = false,
              enabled: !saving,
              decoration: InputDecoration(labelText: s.text('planName')),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: amount,
              enabled: !saving,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: s.text('guestPrice'),
                suffixText: 'TZS',
              ),
            ),
            const SizedBox(height: 12),
            PlanDurationFields(
              value: duration,
              allowSeconds: widget.plan.durationSeconds % 60 != 0,
              enabled: !saving,
              onChanged: (next) => setState(() {
                if (automaticName && next.isValid) {
                  name.text = next.defaultName(s);
                }
                duration = next;
              }),
            ),
            const SizedBox(height: 12),
            FutureBuilder<List<OwnerBandwidthProfile>>(
              future: speeds,
              builder: (context, snap) {
                if (snap.hasError) {
                  return TextButton(
                    onPressed: () => setState(
                      () => speeds = context
                          .read<BandwidthRepository>()
                          .fetchBandwidthProfiles(),
                    ),
                    child: Text(s.text('retry')),
                  );
                }
                if (!snap.hasData) return const LinearProgressIndicator();
                final options = {
                  '': s.text('noSpeedProfile'),
                  for (final p in snap.data!)
                    if (p.status == 'ACTIVE') p.profileId: p.name,
                };
                if (!options.containsKey(profile)) {
                  options[profile] = s.text('inactiveStatus');
                }
                return DropdownButtonFormField<String>(
                  initialValue: profile,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: s.text('bandwidthProfile'),
                  ),
                  items: [
                    for (final entry in options.entries)
                      DropdownMenuItem(
                        value: entry.key,
                        child: Text(entry.value),
                      ),
                  ],
                  onChanged: saving
                      ? null
                      : (v) => setState(() => profile = v ?? ''),
                );
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(s.text('activeStatus')),
              value: active,
              onChanged: saving ? null : (v) => setState(() => active = v),
            ),
            if (error != null)
              Text(
                s.text(error!),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            PrimaryButton(
              label: s.text('saveWifiPlan'),
              isLoading: saving,
              onPressed: saving || !duration.isValid ? null : save,
            ),
          ],
        ),
      ),
    );
  }
}
