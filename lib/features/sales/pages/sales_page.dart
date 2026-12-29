import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/data/owner_repositories.dart';
import '../sales_display.dart';
import '../../../app/app_controller.dart';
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
  late Future<OwnerSalesSummary> summary;
  @override
  void initState() {
    super.initState();
    summary = context.read<SalesRepository>().fetchTodaySalesSummary();
  }

  Future<void> refresh() async {
    setState(() {
      summary = context.read<SalesRepository>().fetchTodaySalesSummary();
    });
    try {
      await summary;
    } catch (_) {
      /* FutureBuilder presents the error. */
    }
  }

  Future<void> open(Widget page) async {
    await Navigator.of(context)
        .push<void>(MaterialPageRoute(builder: (_) => page));
    if (mounted) await refresh();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<OwnerSalesSummary>(
    future: summary,
    builder: (context, snap) {
      final u = SalesLayout(context);
      final app = context.read<AppController>();
      if (snap.hasError) {
        return u.block(
          snap.error,
          refresh,
          () => app.requestTab(0),
          home: true,
        );
      }
      final data = snap.data;
      final settled = data?.settledAmount;
      return u.heroPage(
        u.sales,
        '${u.today}  ·  ${u.all}',
        [
          if (data == null)
            const Center(child: CircularProgressIndicator())
          else ...[
            u.box(
              u.col([
                u.lane([
                  u.disc(Icons.receipt_long_outlined, d: 34),
                  u.sp(11),
                  Expanded(
                    child: u.txt(
                      u.l('Confirmed sales', 'Mauzo yaliyothibitishwa'),
                      15,
                      u.muted,
                      bold,
                    ),
                  ),
                  u.tap(
                    u.ico(Icons.refresh_rounded, 21),
                    refresh,
                    label: u.l('Refresh', 'Onyesha upya'),
                  ),
                ]),
                u.gap(10),
                u.fit(u.txt(money(data.confirmedAmount), 33, u.ink, heavy)),
                u.gap(14),
                u.line(),
                u.gap(13),
                u.lane([
                  u.ico(Icons.account_balance_outlined, 19, u.muted),
                  u.sp(8),
                  Expanded(
                    child: u.txt(u.l('Settled', 'Yaliyolipwa'), 14, u.muted),
                  ),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.sizeOf(context).width * .42,
                    ),
                    child: u.fit(
                      u.txt(
                        settled == null ? u.none : money(settled),
                        16,
                        u.ink,
                        bold,
                      ),
                    ),
                  ),
                ]),
              ]),
              y: 16,
            ),
            if (data.pendingCount != null && data.refundCount != null) ...[
              u.gap(12),
              u.lane([
                for (final (label, count, filter, icon) in [
                  (
                    u.label('PENDING'),
                    data.pendingCount!,
                    PaymentFilter.pending,
                    Icons.schedule,
                  ),
                  (
                    u.l('Refunds', 'Marejesho'),
                    data.refundCount!,
                    PaymentFilter.refunds,
                    Icons.replay_rounded,
                  ),
                ]) ...[
                  if (filter == PaymentFilter.refunds) u.sp(10),
                  Expanded(
                    child: u.tap(
                      u.box(
                        u.lane([
                          u.ico(icon, 18),
                          u.sp(6),
                          Expanded(child: u.fit(u.txt(label, 14, u.ink, bold))),
                          u.sp(5),
                          u.txt('$count', 16, u.accent, heavy),
                          u.ico(Icons.chevron_right_rounded, 16, u.muted),
                        ]),
                        x: 11,
                        y: 15,
                        r: 16,
                        shadow: false,
                      ),
                      () => open(
                        GuestPaymentActivityPage(initial: filter, today: true),
                      ),
                    ),
                  ),
                ],
              ]),
            ],
            u.gap(21),
            u.tap(
              u.h(
                u.l('Latest payments', 'Malipo ya hivi karibuni'),
                u.l('See all', 'Yote'),
              ),
              () => open(const GuestPaymentActivityPage()),
            ),
            u.gap(10),
            if (data.latest.isEmpty)
              u.box(
                u.col([
                  u.gap(11),
                  Center(
                    child: u.disc(Icons.receipt_long_outlined, d: 50, r: 25),
                  ),
                  u.gap(12),
                  u.txt(
                    u.l('No payments today', 'Hakuna malipo leo'),
                    18,
                    u.ink,
                    bold,
                    TextAlign.center,
                  ),
                  u.gap(10),
                ]),
              )
            else
              u.group([
                for (final sale in data.latest.take(3))
                  u.transaction(
                    sale,
                    () => open(
                      PaymentDetailPage(saleId: sale.saleId, fromSales: true),
                    ),
                  ),
              ]),
            u.gap(17),
            u.group([
              for (final (ic, s, page) in [
                (
                  Icons.insert_chart_outlined_rounded,
                  u.reports,
                  const ReportsPage(),
                ),
                (
                  Icons.people_alt_outlined,
                  u.l('Agents and resellers', 'Mawakala na wauzaji'),
                  const AgentsPage(),
                ),
              ])
                u.tap(
                  u.pad(
                    u.lane([
                      u.ico(ic, 22),
                      u.sp(12),
                      Expanded(child: u.txt(s, 15, u.ink, bold)),
                      u.ico(Icons.chevron_right_rounded, 20, u.muted),
                    ]),
                    1,
                    16,
                  ),
                  () => open(page),
                ),
            ]),
          ],
        ],
        action: () => app.requestTab(4),
        label: u.l('More', 'Zaidi'),
        refresh: refresh,
      );
    },
  );
}
