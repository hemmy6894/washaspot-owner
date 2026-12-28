import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/brand_header.dart';
import '../../../shared/widgets/primary_button.dart';
import '../sales_display.dart';
import 'agents_page.dart';
import 'guest_payment_activity_page.dart';
import 'payment_detail_page.dart';
import 'reports_page.dart';

class SalesPage extends StatefulWidget {
  const SalesPage({super.key});

  @override
  State<SalesPage> createState() => _SalesPageState();
}

class _SalesPageState extends State<SalesPage> {
  late Future<List<OwnerGuestSale>> _sales;
  late Future<OwnerSalesSummary> _summary;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final repository = context.read<SalesRepository>();
    _sales = repository.fetchGuestSales();
    _summary = repository.fetchTodaySalesSummary();
  }

  void _reload() => setState(_load);

  void _open(Widget page) =>
      Navigator.of(context)
          .push<void>(MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return SafeArea(
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
              children: [
                const BrandHeader(),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        strings.text('wifiSales'),
                        style: theme.textTheme.headlineMedium,
                      ),
                    ),
                    PopupMenuButton<String>(
                      tooltip: strings.text('more'),
                      icon: const Icon(Icons.more_vert),
                      onSelected: (value) => _open(
                        value == 'reports'
                            ? const ReportsPage()
                            : const AgentsPage(),
                      ),
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'reports',
                          child: Text(strings.text('reportsAndExports')),
                        ),
                        PopupMenuItem(
                          value: 'agents',
                          child: Text(strings.text('resellersAndAgents')),
                        ),
                      ],
                    ),
                  ],
                ),
                Text(
                  '${strings.text('allLocations')} · ${strings.text('today')}',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 28),
                FutureBuilder<OwnerSalesSummary>(
                  future: _summary,
                  builder: (context, snapshot) {
                    final total = snapshot.data?.confirmedAmount;
                    final settled = snapshot.data?.settledAmount;
                    final loading =
                        snapshot.connectionState != ConnectionState.done;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _InfoCard(
                          title:
                              '${strings.text('customersPaid')} · ${loading
                                  ? '…'
                                  : total == null
                                  ? '—'
                                  : 'TZS ${NumberFormat.decimalPattern('en').format(total)}'}',
                          subtitle: snapshot.hasError
                              ? saleReadError(snapshot.error, strings)
                              : strings.text('customersPaidHint'),
                          onTap: snapshot.hasError ? _reload : null,
                        ),
                        const SizedBox(height: 12),
                        _InfoCard(
                          title:
                              '${strings.text('moneySettled')} · ${loading
                                  ? '…'
                                  : settled == null
                                  ? '—'
                                  : 'TZS ${NumberFormat.decimalPattern('en').format(settled)}'}',
                          subtitle: settled == null && !loading
                              ? strings.text('settledUnavailable')
                              : strings.text('settledHint'),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 12),
                FutureBuilder<List<OwnerGuestSale>>(
                  future: _sales,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const _InfoCard(title: '…', subtitle: '');
                    }
                    if (snapshot.hasError) {
                      return _InfoCard(
                        title: saleReadError(snapshot.error, strings),
                        subtitle: strings.text('retry'),
                        onTap: _reload,
                      );
                    }
                    final sales = snapshot.data ?? const [];
                    final pending = sales
                        .where((sale) => sale.status == 'PENDING')
                        .firstOrNull;
                    final refund = sales
                        .where(
                          (sale) =>
                              sale.refundStatus != null &&
                              sale.refundStatus != 'NONE' &&
                              sale.refundStatus != 'NOT_REQUESTED',
                        )
                        .firstOrNull;
                    return _InfoCard(
                      children: [
                        if (pending != null)
                          _LinkRow(
                            title: orderLabel(pending.saleId, strings),
                            subtitle:
                                '${saleStatusLabel(pending.status, strings)} · ${strings.text('notIncludedConfirmed')}',
                            onTap: () => _open(
                              PaymentDetailPage(saleId: pending.saleId),
                            ),
                          )
                        else
                          _LinkRow(
                            title: strings.text('paymentActivity'),
                            subtitle: sales.isEmpty
                                ? strings.text('noGuestSales')
                                : strings.text('confirmedSales'),
                            onTap: () =>
                                _open(const GuestPaymentActivityPage()),
                          ),
                        Divider(color: theme.colorScheme.outline),
                        _LinkRow(
                          title: strings.text('refundReview'),
                          subtitle: strings.text('refundReviewHint'),
                          onTap: () => _open(
                            refund == null
                                ? const GuestPaymentActivityPage()
                                : PaymentDetailPage(saleId: refund.saleId),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 12),
                _InfoCard(
                  title: strings.text('subscriptionFeeSeparate'),
                  subtitle: strings.text('subscriptionFeeHint'),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
            child: PrimaryButton(
              label: strings.text('viewReconcilePayments'),
              onPressed: () => _open(const GuestPaymentActivityPage()),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({this.title, this.subtitle, this.children, this.onTap});
  final String? title;
  final String? subtitle;
  final List<Widget>? children;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: SizedBox(
        width: double.infinity,
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: children == null
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title ?? '',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(subtitle ?? '', style: theme.textTheme.bodySmall),
                    ],
                  )
                : Column(children: children!),
          ),
        ),
      ),
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(subtitle, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    );
  }
}
