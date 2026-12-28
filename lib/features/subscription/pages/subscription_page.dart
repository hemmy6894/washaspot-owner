import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../../app/app_strings.dart';
import '../../../app/washaspot_theme.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/secondary_text_button.dart';
import '../../../shared/formatters/owner_day_month.dart';
import 'invoices_page.dart';

class SubscriptionPage extends StatefulWidget {
  const SubscriptionPage({super.key});

  @override
  State<SubscriptionPage> createState() => _SubscriptionPageState();
}

class _SubscriptionPageState extends State<SubscriptionPage> {
  late Future<SubscriptionSnapshot> _subscription;
  bool _reviewing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _subscription = context.read<SubscriptionRepository>().fetchSubscription();
  }

  void _openInvoices() => Navigator.of(
    context,
  ).push<void>(MaterialPageRoute<void>(builder: (_) => const InvoicesPage()));

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return PopScope(
      canPop: !_reviewing,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _reviewing) setState(() => _reviewing = false);
      },
      child: Scaffold(
        appBar: OwnerAppBar(
          title: strings.text(
            _reviewing ? 'yourSubscription' : 'yourWashaSpotSubscription',
          ),
          leading: _reviewing
              ? BackButton(onPressed: () => setState(() => _reviewing = false))
              : null,
        ),
        body: FutureBuilder<SubscriptionSnapshot>(
          future: _subscription,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _SubscriptionState(
                message: strings.text('apiRequestFailed'),
                action: PrimaryButton(
                  label: strings.text('retry'),
                  onPressed: () => setState(_load),
                ),
              );
            }
            if (!snapshot.hasData) {
              return _SubscriptionState(
                message: strings.text('loading'),
                action: const Center(child: CircularProgressIndicator()),
              );
            }
            final value = snapshot.data!;
            final active = value.status == 'ACTIVE';
            final expiry = value.validUntil == null
                ? strings.text('notAvailable')
                : ownerDayMonth(strings, value.validUntil!.toLocal());
            final amount =
                '${value.currency} ${NumberFormat.decimalPattern('en').format(value.priceAmount)}';
            final monthly = value.billingInterval == 'MONTHLY';
            final interval = strings.text(
              monthly ? 'monthlyInterval' : 'yearlyInterval',
            );
            final status = switch (value.status) {
              'ACTIVE' => strings.text('activeStatus'),
              'UNPAID' => strings.text('unpaid'),
              'EXPIRED' => strings.text('expired'),
              _ => strings.text('paymentPending'),
            };
            return Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
                    children: [
                      Text(
                        strings.businessSubscriptionLabel(context),
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 18),
                      NoticeCard(
                        title: _reviewing
                            ? '${strings.text(monthly ? 'monthlyPlan' : 'yearlyPlan')} · $amount'
                            : strings.text('subscriptionStatusAmount', {
                                'status': status.toLowerCase(),
                                'amount': amount,
                                'interval': interval,
                              }),
                        message: active && value.validUntil != null
                            ? strings.text(
                                _reviewing
                                    ? 'currentStatusRenews'
                                    : 'nextRenewal',
                                {'date': expiry},
                              )
                            : status,
                        color: active
                            ? context.ownerColors.success
                            : context.ownerColors.warning,
                        surface: active
                            ? context.ownerColors.successSurface
                            : context.ownerColors.warningSurface,
                        showAccentBar: true,
                      ),
                      const SizedBox(height: 12),
                      if (_reviewing)
                        _InfoCard(
                          title: strings.text('subscriptionPlanLimitsHeading'),
                          message: strings.text('planDetailsUnavailable'),
                        )
                      else ...[
                        _InfoCard(
                          title: strings.text('thisPaysForApp'),
                          message: strings.text('separateFromWifiSales'),
                        ),
                        const SizedBox(height: 12),
                        _InfoCard(
                          title: strings.text('invoices'),
                          message: strings.text('invoicesDescription'),
                          onTap: _openInvoices,
                        ),
                      ],
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 9, 18, 12),
                  child: Column(
                    children: [
                      PrimaryButton(
                        label: strings.text(
                          _reviewing ? 'viewInvoices' : 'reviewSubscription',
                        ),
                        onPressed: _reviewing
                            ? _openInvoices
                            : () => setState(() => _reviewing = true),
                      ),
                      SecondaryTextButton(
                        label: strings.text(
                          _reviewing ? 'returnToSettings' : 'viewInvoices',
                        ),
                        onPressed: _reviewing
                            ? () => Navigator.of(context).pop()
                            : _openInvoices,
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.title, required this.message, this.onTap});

  final String title;
  final String message;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: 2),
                  Text(message, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            if (onTap != null) const Icon(Icons.chevron_right_rounded),
          ],
        ),
      ),
    ),
  );
}

class _SubscriptionState extends StatelessWidget {
  const _SubscriptionState({required this.message, required this.action});

  final String message;
  final Widget action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [Text(message), const SizedBox(height: 16), action],
      ),
    ),
  );
}
