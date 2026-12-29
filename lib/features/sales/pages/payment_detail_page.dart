import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../app/washaspot_theme.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/secondary_text_button.dart';
import '../../plans/plan_duration.dart';
import '../sales_display.dart';
import '../widgets/sales_bottom_navigation.dart';

class PaymentDetailPage extends StatefulWidget {
  const PaymentDetailPage({super.key, required this.saleId});
  final String saleId;

  @override
  State<PaymentDetailPage> createState() => _PaymentDetailPageState();
}

class _PaymentDetailPageState extends State<PaymentDetailPage> {
  late Future<OwnerGuestSale> _sale;
  late Future<OwnerSite?> _site;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _sale = context.read<SalesRepository>().fetchGuestSale(widget.saleId);
    final sites = context.read<SiteRepository>();
    _site = () async {
      try {
        final sale = await _sale;
        if (sale.siteId == null) return null;
        return await sites.fetchSite(sale.siteId!);
      } catch (_) {
        return null;
      }
    }();
  }

  String _planLabel(OwnerGuestSale sale, AppStrings strings) {
    final duration = sale.durationSeconds;
    if (duration == null || duration <= 0) return sale.packageName ?? '';
    final period = PlanDuration.fromSeconds(duration, name: sale.packageName);
    return switch (period.unit) {
      PlanUnit.day => strings.text('dayPass', {'count': period.count}),
      PlanUnit.hour => strings.text('hourPass', {'count': period.count}),
      _ => period.label(strings),
    };
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: OwnerAppBar(
        title: orderLabel(widget.saleId, strings),
        showDivider: true,
      ),
      bottomNavigationBar: const SalesBottomNavigation(),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: FutureBuilder<OwnerGuestSale>(
                  future: _sale,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError || snapshot.data == null) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(saleReadError(snapshot.error, strings)),
                          TextButton(
                            onPressed: () => setState(_load),
                            child: Text(strings.text('retry')),
                          ),
                        ],
                      );
                    }
                    final sale = snapshot.data!;
                    final isConfirmed = sale.status == 'CONFIRMED';
                    final isFailed = sale.status == 'FAILED';
                    final statusColor = isConfirmed
                        ? context.ownerColors.success
                        : isFailed
                        ? context.ownerColors.danger
                        : context.ownerColors.warning;
                    final statusSurface = isConfirmed
                        ? context.ownerColors.successSurface
                        : isFailed
                        ? context.ownerColors.dangerSurface
                        : context.ownerColors.warningSurface;
                    final statusTitle = switch (sale.status) {
                      'CONFIRMED' => strings.text('paymentConfirmed'),
                      'PENDING' => strings.text('pendingProviderConfirmation'),
                      'FAILED' => strings.text('paymentFailed'),
                      _ => strings.text('paymentUnconfirmed'),
                    };
                    final refund = switch (sale.refundStatus) {
                      'CONFIRMED' => strings.text('refundConfirmed'),
                      'PENDING' ||
                      'REQUESTED' ||
                      'PROCESSING' => strings.text('refundPending'),
                      'FAILED' || 'REJECTED' => strings.text('refundFailed'),
                      null ||
                      'NONE' ||
                      'NOT_REQUESTED' => strings.text('noConfirmedRefund'),
                      final value => '${strings.text('refundStatus')}: $value',
                    };
                    return ListView(
                      children: [
                        FutureBuilder<OwnerSite?>(
                          future: _site,
                          builder: (context, siteSnapshot) {
                            final place = siteSnapshot.data?.name;
                            final plan = _planLabel(sale, strings);
                            final labels = [?place, if (plan.isNotEmpty) plan];
                            return Text(
                              labels.join(' · '),
                              style: theme.textTheme.bodySmall,
                            );
                          },
                        ),
                        const SizedBox(height: 18),
                        NoticeCard(
                          title: statusTitle,
                          message:
                              '${saleAmount(sale)} · ${sale.paymentMethod == 'MOBILE_MONEY' ? strings.text('mobileMoney') : sale.paymentMethod}',
                          color: statusColor,
                          surface: statusSurface,
                          showAccentBar: true,
                        ),
                        const SizedBox(height: 12),
                        Card(
                          margin: EdgeInsets.zero,
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  strings.text('refundStatus'),
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(refund, style: theme.textTheme.bodySmall),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              PrimaryButton(
                label: strings.text('checkPaymentStatus'),
                onPressed: () => setState(_load),
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: SecondaryTextButton(
                  foregroundColor: context.ownerColors.accent,
                  onPressed: () => Navigator.of(context).pop(),
                  label: strings.text('backToPayments'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
