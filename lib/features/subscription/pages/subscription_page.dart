import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/data/owner_repositories.dart';
import '../billing_layout.dart';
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
    return PopScope(
      canPop: !_reviewing,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _reviewing) setState(() => _reviewing = false);
      },

      child: FutureBuilder<SubscriptionSnapshot>(
        future: _subscription,
        builder: (context, state) {
          final ui = _SubscriptionLayout(context);
          if (!state.hasData) {
            return ui.readState(
              ui.l('Subscription', 'Usajili'),
              state,
              () => setState(_load),
            );
          }
          return ui.subscription(
            state.requireData,
            review: _reviewing,
            openInvoices: _openInvoices,
            reviewPlan: () => setState(() => _reviewing = true),
            close: () => Navigator.of(context).pop(),
            back: () => setState(() => _reviewing = false),
          );
        },
      ),
    );
  }
}

class _SubscriptionLayout extends BillingLayout {
  _SubscriptionLayout(super.context);
  Widget subscription(
    SubscriptionSnapshot data, {
    required bool review,
    required VoidCallback openInvoices,
    required VoidCallback reviewPlan,
    required VoidCallback close,
    required VoidCallback back,
  }) {
    final active = data.status == 'ACTIVE';
    final status = switch (data.status) {
      'ACTIVE' => l('Active', 'Unaendelea'),
      'EXPIRED' => strings.text('expired'),
      'UNPAID' => strings.text('unpaid'),
      _ => strings.text('paymentPending'),
    };
    final monthly = data.billingInterval == 'MONTHLY';
    final annual = data.billingInterval == 'YEARLY';
    final name = monthly
        ? l('Monthly plan', 'Mpango wa mwezi')
        : annual
        ? l('Yearly plan', 'Mpango wa mwaka')
        : l('Plan', 'Mpango');
    return page(
      review
          ? l('Review subscription', 'Maelezo ya usajili')
          : l('Subscription', 'Usajili'),
      [
        Container(
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: const Color(0xff003d36).withAlpha(16),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: col([
              Stack(
                children: [
                  panorama(h: 193),
                  pad(
                    col([
                      gap(19),
                      lane([
                        Expanded(child: fit(txt(business, 16, white, bold))),
                        sp(8),
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: fit(
                              badge(status, hero: active, type: active ? 0 : 1),
                            ),
                          ),
                        ),
                      ]),
                      gap(28),
                      txt(name, 15, foam),
                      gap(3),
                      fit(
                        txt(
                          money(data.currency, data.priceAmount),
                          29,
                          white,
                          heavy,
                        ),
                      ),
                    ]),
                    19,
                  ),
                ],
              ),
              pad(
                lane([
                  ico(Icons.event_repeat_rounded, 21),
                  sp(10),
                  Expanded(
                    child: txt(
                      active
                          ? l('Next renewal', 'Malipo yajayo')
                          : l('Valid until', 'Mwisho wa usajili'),
                      14,
                      muted,
                    ),
                  ),
                  txt(nextDate(data.validUntil), 15, ink, bold),
                ]),
                18,
                17,
              ),
            ]),
          ),
        ),
        gap(20),
        if (review) ...[
          box(
            col([
              txt(l('Plan details', 'Maelezo ya mpango'), 18, ink, bold),
              gap(3),
              detail(
                l('Billing cycle', 'Kipindi cha malipo'),
                monthly
                    ? l('Monthly', 'Kila mwezi')
                    : annual
                    ? l('Yearly', 'Kila mwaka')
                    : '—',
              ),
              line(),
              detail(
                l('Plan limits', 'Vikomo'),
                l('Not specified', 'Havijatajwa'),
              ),
            ]),
            y: 16,
          ),
        ] else ...[
          InkWell(
            onTap: openInvoices,
            child: info(
              Icons.receipt_long_outlined,
              l('Invoices', 'Ankara'),
              l('View charges and payments.', 'Angalia ada na malipo.'),
              link: true,
            ),
          ),
          gap(18),
          pad(
            lane([
              ico(Icons.info_outline_rounded, 19, muted),
              sp(10),
              Expanded(
                child: txt(
                  l(
                    'Your app subscription is separate from Wi-Fi sales.',
                    'Ada hii ni ya WashaSpot. Mauzo ya Wi-Fi yanahesabiwa kando.',
                  ),
                  14,
                  muted,
                  reg,
                ),
              ),
            ], align: CrossAxisAlignment.start),
            4,
          ),
        ],
      ],
      onBack: review ? back : null,
      actions: [
        primary(
          review
              ? l('View invoices', 'Angalia ankara')
              : l('Review subscription', 'Angalia usajili'),
          arrow: true,
          onPressed: review ? openInvoices : reviewPlan,
        ),
        gap(4),
        secondary(
          review
              ? l('Back to settings', 'Rudi kwenye mipangilio')
              : l('View invoices', 'Angalia ankara'),
          onPressed: review ? close : openInvoices,
        ),
      ],
    );
  }
}
