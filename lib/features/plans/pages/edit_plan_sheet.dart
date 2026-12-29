import 'package:intl/intl.dart';

import '../plan_layout.dart';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/data/owner_repositories.dart';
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
    text: NumberFormat('#,##0', 'en').format(widget.plan.priceAmount),
  );
  late PlanDuration duration = PlanDuration.fromSeconds(
    widget.plan.durationSeconds,
    name: widget.plan.name,
  );
  late bool automaticName;
  late bool active = widget.plan.enabled;
  late String profile = widget.plan.bandwidthProfileId ?? '';
  late Future<List<OwnerBandwidthProfile>> speeds;
  bool saving = false;
  String? error;

  @override
  void initState() {
    super.initState();
    automaticName = duration.matchesName(widget.plan.name);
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
    final value = int.tryParse(amount.text.trim().replaceAll(',', ''));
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
    } catch (_) {
      if (mounted) setState(() => error = 'apiRequestFailed');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = PlanLayout(context), s = u.strings;
    return PopScope(
      canPop: !saving,
      child: u.page(
        u.edit,
        [
          u.input(
            u.l('Plan name', 'Jina la kifurushi'),
            name,
            Icons.wifi_rounded,
            changed: (_) => automaticName = false,
            enabled: !saving,
          ),
          PlanDurationFields(
            enabled: !saving,
            value: duration,
            allowSeconds: widget.plan.durationSeconds % 60 != 0,
            onChanged: (value) => setState(() {
              duration = value;
              if (automaticName && value.isValid) {
                name.text = value.defaultName(s);
              }
            }),
          ),
          u.input(
            u.priceLabel,
            amount,
            Icons.payments_outlined,
            prefix: 'TZS     ',
            keyboard: TextInputType.number,
            enabled: !saving,
          ),
          FutureBuilder<List<OwnerBandwidthProfile>>(
            future: speeds,
            builder: (context, snap) {
              if (snap.hasError) {
                return u.error(
                  snap.error,
                  retryAction: () => setState(
                    () => speeds = context
                        .read<BandwidthRepository>()
                        .fetchBandwidthProfiles(),
                  ),
                );
              }
              if (!snap.hasData) return const LinearProgressIndicator();
              final options = {
                '': s.text('noSpeedProfile'),
                for (final item in snap.data!)
                  if (item.status == 'ACTIVE')
                    item.profileId: item.name == 'Standard'
                        ? u.l('Standard', 'Kawaida')
                        : item.name,
              };
              options.putIfAbsent(profile, () => s.text('inactiveStatus'));
              return u.dropdown(
                u.profile,
                profile,
                options,
                saving
                    ? null
                    : (v) {
                        if (v != null) setState(() => profile = v);
                      },
                icon: Icons.speed,
              );
            },
          ),
          u.box(
            u.lane([
              Expanded(
                child: u.txt(
                  u.l('Available to guests', 'Kwa wageni'),
                  16,
                  u.ink,
                  bold,
                ),
              ),
              Switch(
                value: active,
                onChanged: saving
                    ? null
                    : (value) => setState(() => active = value),
              ),
            ]),
            y: 5,
          ),
          if (error != null) u.issue(error!),
        ],
        actions: [
          u.primary(
            u.l('Save changes', 'Hifadhi mabadiliko'),
            onPressed: duration.isValid ? save : null,
            loading: saving,
            arrow: true,
          ),
          u.secondary(
            u.cancel,
            onPressed: saving ? null : () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}
