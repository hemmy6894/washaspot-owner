import 'package:material_ui/material_ui.dart';

import '../../app/app_strings.dart';
import 'plan_layout.dart';

enum PlanUnit {
  minute(60),
  hour(3600),
  day(86400),
  month(30 * 86400),
  second(1);

  const PlanUnit(this.seconds);
  final int seconds;
  int get limit => 31536000 ~/ seconds;
}

class PlanDuration {
  const PlanDuration(this.count, this.unit);

  final int count;
  final PlanUnit unit;
  bool get isValid => count > 0 && count <= unit.limit;
  int get seconds => count * unit.seconds;

  // The API stores seconds. Keep the unit in a generated name when possible,
  // otherwise pick the largest exact unit without rounding legacy plans.
  factory PlanDuration.fromSeconds(int seconds, {String? name}) {
    PlanDuration? largest;
    for (final unit in const [
      PlanUnit.month,
      PlanUnit.day,
      PlanUnit.hour,
      PlanUnit.minute,
      PlanUnit.second,
    ]) {
      if (seconds % unit.seconds != 0) continue;
      final duration = PlanDuration(seconds ~/ unit.seconds, unit);
      if (name != null && duration.matchesName(name)) return duration;
      largest ??= duration;
    }
    // Match the 24-hour default on create when a custom name carries no unit.
    if (seconds == PlanUnit.day.seconds && name != null) {
      return const PlanDuration(24, PlanUnit.hour);
    }
    return largest!;
  }

  String label(AppStrings strings) => strings.text(
    'pass_${unit.name}${count == 1 ? '' : 's'}',
    {'count': count},
  );

  String defaultName(AppStrings strings) => strings.text(
    unit == PlanUnit.month && count == 1
        ? 'wifi_singleMonth'
        : 'wifi_${unit.name}',
    {'count': count},
  );

  bool matchesName(String name) {
    final value = name.trim().toLowerCase();
    return value == '$count-${unit.name} wi-fi' ||
        value == '$count-${unit.name} pass' ||
        value == '$count-${unit.name} wi-fi pass' ||
        value == defaultName(const AppStrings(Locale('sw'))).toLowerCase();
  }
}

class PlanDurationFields extends StatelessWidget {
  const PlanDurationFields({
    super.key,
    required this.value,
    required this.onChanged,
    this.enabled = true,
    this.allowSeconds = false,
  });

  final PlanDuration value;
  final ValueChanged<PlanDuration> onChanged;
  final bool enabled;
  final bool allowSeconds;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final u = PlanLayout(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        u.txt(u.duration, 14, u.ink, bold),
        u.gap(7),
        Row(
          children: [
            SizedBox(
              width: 81,
              child: TextFormField(
                key: const ValueKey('bundle-count'),
                initialValue: value.count.toString(),
                enabled: enabled,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, fontWeight: bold, color: u.ink),
                decoration: u.decoration(),
                onChanged: (text) {
                  final count = RegExp(r'^[0-9]{1,8}$').hasMatch(text)
                      ? int.parse(text)
                      : 0;
                  onChanged(PlanDuration(count, value.unit));
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<PlanUnit>(
                key: const ValueKey('bundle-unit'),
                initialValue: value.unit,
                icon: u.dropdownIcon,
                style: TextStyle(fontSize: 16, color: u.ink, fontWeight: reg),
                isExpanded: true,
                decoration: u.decoration(Icons.schedule),
                items: [
                  for (final unit in PlanUnit.values)
                    if (unit != PlanUnit.second || allowSeconds)
                      DropdownMenuItem(
                        value: unit,
                        child: Text(strings.text('unit_${unit.name}')),
                      ),
                ],
                onChanged: enabled
                    ? (unit) {
                        if (unit != null) {
                          onChanged(PlanDuration(value.count, unit));
                        }
                      }
                    : null,
              ),
            ),
          ],
        ),
        u.gap(9),
        u.txt(
          u.l('Minutes, hours, days or months', 'Dakika, saa, siku au miezi'),
          13,
          u.muted,
          reg,
        ),
        if (value.unit == PlanUnit.month)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              strings.text('monthLength'),
              style: theme.textTheme.bodySmall,
            ),
          ),
        if (!value.isValid)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              strings.text('durationRange', {'limit': value.unit.limit}),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
        u.gap(17),
      ],
    );
  }
}
