import 'package:material_ui/material_ui.dart';

import '../../app/app_strings.dart';
import '../../app/washaspot_theme.dart';
import '../../core/data/owner_repositories.dart';
import '../../shared/widgets/primary_button.dart';
import 'plan_display.dart';

class NewVoucherBatchCard extends StatelessWidget {
  const NewVoucherBatchCard({
    super.key,
    required this.plan,
    required this.site,
    required this.price,
    required this.quantity,
    required this.onPlan,
    required this.onQuantity,
    required this.onReview,
  });

  final String plan;
  final String site;
  final String price;
  final int quantity;
  final VoidCallback? onPlan;
  final ValueChanged<int>? onQuantity;
  final VoidCallback? onReview;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            enabled: onPlan != null,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 6,
            ),
            horizontalTitleGap: 12,
            leading: const _BatchIcon(icon: Icons.wifi_rounded),
            title: Text(plan, style: theme.textTheme.titleMedium),
            subtitle: LayoutBuilder(
              builder: (context, constraints) {
                final compact =
                    constraints.maxWidth < 184 ||
                    MediaQuery.textScalerOf(context).scale(14) > 17;
                return Text(
                  compact ? '$site\n$price' : '$site · $price',
                  style: compact
                      ? theme.textTheme.bodySmall
                      : theme.textTheme.bodyMedium,
                );
              },
            ),
            trailing: Icon(
              Icons.expand_more_rounded,
              color: context.ownerColors.accent,
            ),
            onTap: onPlan,
          ),
          const Divider(indent: 16, endIndent: 16),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  strings.text('batchQuantity'),
                  style: theme.textTheme.labelLarge,
                ),
                const SizedBox(height: 9),
                _sizes(strings),
                const SizedBox(height: 16),
                PrimaryButton(
                  label: strings.text('reviewAndGenerate'),
                  icon: Icons.confirmation_number_outlined,
                  cornerRadius: 12,
                  enabled: onReview != null,
                  onPressed: onReview,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sizes(AppStrings strings) => LayoutBuilder(
    builder: (context, constraints) {
      final narrow =
          constraints.maxWidth < 235 ||
          MediaQuery.textScalerOf(context).scale(14) > 18;
      return Wrap(
        spacing: 10,
        runSpacing: 8,
        children: [
          for (final count in OwnerVoucherBatch.sizes)
            SizedBox(
              width: narrow
                  ? constraints.maxWidth
                  : (constraints.maxWidth - 10) / 2,
              child: _QuantityOption(
                selected: quantity == count,
                label: '$count ${strings.text('vouchers')}',
                onTap: onQuantity == null ? null : () => onQuantity!(count),
              ),
            ),
        ],
      );
    },
  );
}

class _BatchIcon extends StatelessWidget {
  const _BatchIcon({required this.icon});
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: 42,
    height: 42,
    decoration: BoxDecoration(
      color: context.ownerColors.successSurface,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Icon(icon, color: context.ownerColors.accent, size: 23),
  );
}

class _QuantityOption extends StatelessWidget {
  const _QuantityOption({
    required this.selected,
    required this.label,
    required this.onTap,
  });
  final bool selected;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = context.ownerColors.accent;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected
            ? context.ownerColors.successSurface
            : theme.colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(11),
          side: BorderSide(
            color: selected ? accent : theme.colorScheme.outline,
            width: selected ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 18,
                  color: selected ? accent : theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: selected ? accent : theme.colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class VoucherBatchCard extends StatelessWidget {
  const VoucherBatchCard({
    super.key,
    required this.batch,
    required this.plan,
    required this.site,
    required this.onTap,
  });
  final OwnerVoucherBatch batch;
  final String plan;
  final String site;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final colors = context.ownerColors;
    final redeemed = batch.redeemedCount;
    final failed = batch.status == 'FAILED';
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const _BatchIcon(icon: Icons.confirmation_number_outlined),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(plan, style: theme.textTheme.titleMedium),
                        Text(
                          '$site · ${voucherBatchReference(batch.batchId)}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (batch.isReady) ...[
                if (redeemed != null &&
                    redeemed >= 0 &&
                    redeemed <= batch.voucherCount) ...[
                  LinearProgressIndicator(
                    value: redeemed / batch.voucherCount,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(6),
                    color: colors.accent,
                    backgroundColor: colors.chartTrack,
                    semanticsLabel: strings.text('batchRedeemed'),
                  ),
                  const SizedBox(height: 13),
                ],
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final (label, count) in [
                      ('batchIssued', batch.voucherCount),
                      ('batchRedeemed', redeemed),
                      ('batchUnused', batch.unusedCount),
                    ])
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              count?.toString() ?? '—',
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: label == 'batchRedeemed'
                                    ? colors.accent
                                    : null,
                              ),
                            ),
                            Text(
                              strings.text(label),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ] else
                Row(
                  children: [
                    Icon(
                      failed ? Icons.error_outline : Icons.schedule,
                      size: 18,
                      color: failed ? colors.danger : colors.warning,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${strings.text(failed ? 'batchNotCreated' : 'generatingVouchers')} · ${batch.requestedQuantity} ${strings.text('vouchers')}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: failed ? colors.danger : colors.warning,
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
