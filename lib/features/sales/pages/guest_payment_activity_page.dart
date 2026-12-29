import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/data/owner_repositories.dart';
import '../sales_display.dart';
import 'payment_detail_page.dart';

enum PaymentFilter {
  all(null),
  confirmed('CONFIRMED'),
  pending('PENDING'),
  failed('FAILED'),
  unverified('RECONCILIATION_REQUIRED'),
  refunds(null);

  const PaymentFilter(this.status);
  final String? status;
}

class GuestPaymentActivityPage extends StatefulWidget {
  const GuestPaymentActivityPage({
    super.key,
    this.initial = PaymentFilter.all,
    this.today = false,
  });
  final PaymentFilter initial;
  final bool today;
  @override
  State<GuestPaymentActivityPage> createState() => _ActivityState();
}

class _ActivityState extends State<GuestPaymentActivityPage> {
  late PaymentFilter selected = widget.initial;
  int page = 0, revision = 0;
  bool loading = false, more = false;
  Object? failure;
  final sales = <String, OwnerGuestSale>{};
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load({bool append = false, PaymentFilter? filter}) async {
    if (append && (loading || !more)) return;
    final request = ++revision;
    setState(() {
      selected = filter ?? selected;
      if (!append) {
        page = 0;
        sales.clear();
        more = false;
      }
      loading = true;
      failure = null;
    });
    try {
      final result = await context.read<SalesRepository>().fetchGuestSalesPage(
        status: selected.status,
        refunds: selected == PaymentFilter.refunds,
        today: widget.today,
        page: page + 1,
      );
      if (!mounted || revision != request) return;
      setState(() {
        for (final sale in result.sales) {
          sales[sale.saleId] = sale;
        }
        page++;
        more = result.hasMore;
        loading = false;
      });
    } catch (error) {
      if (!mounted || revision != request) return;
      setState(() {
        failure = error;
        loading = false;
        if (denied(error)) sales.clear();
      });
    }
  }

  Future<void> open(String id) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => PaymentDetailPage(saleId: id)),
    );
    if (mounted) await load();
  }

  @override
  Widget build(BuildContext context) {
    final u = SalesLayout(context);
    if (failure != null && sales.isEmpty) {
      return u.block(failure, load, () => Navigator.maybePop(context));
    }
    final groups = <String, List<OwnerGuestSale>>{};
    for (final sale in sales.values) {
      (groups[u.day(sale)] ??= []).add(sale);
    }
    return u.page(
      u.payments,
      [
        u.lane([
          u.ico(Icons.place_outlined),
          u.sp(7),
          Expanded(
            child: u.txt(
              widget.today ? '${u.today} · ${u.all}' : u.all,
              15,
              u.muted,
            ),
          ),
          u.tap(
            u.ico(Icons.refresh_rounded),
            load,
            label: u.l('Refresh', 'Onyesha upya'),
          ),
        ]),
        u.gap(19),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: [
            for (final f in PaymentFilter.values)
              Semantics(
                selected: selected == f,
                child: u.tap(
                  u.box(
                    u.txt(
                      switch (f) {
                        PaymentFilter.all => u.l('All', 'Yote'),
                        PaymentFilter.refunds => u.l('Refunds', 'Marejesho'),
                        _ => u.label(f.status!),
                      },
                      14,
                      f == selected ? u.c.onPrimary : u.ink,
                      bold,
                    ),
                    fill: f == selected ? u.c.primary : null,
                    x: 12,
                    y: 11,
                    r: 14,
                    shadow: false,
                  ),
                  () => load(filter: f),
                ),
              ),
          ],
        ),
        u.gap(23),
        for (final group in groups.entries) ...[
          u.h(group.key),
          u.gap(11),
          u.group([
            for (final sale in group.value)
              u.transaction(sale, () => open(sale.saleId)),
          ]),
          u.gap(16),
        ],
        if (loading)
          const Center(child: CircularProgressIndicator())
        else if (sales.isEmpty)
          u.box(u.txt(u.strings.text('noGuestSales'), 15, u.muted)),
        if (selected == PaymentFilter.pending && sales.isNotEmpty)
          u.note(
            Icons.schedule,
            u.l(
              'Pending payments are excluded from confirmed sales.',
              'Malipo yanayosubiri hayajumuishwi kwenye mauzo yaliyothibitishwa.',
            ),
          ),
        if (failure != null)
          u.error(failure, retryAction: () => load(append: true)),
      ],
      actions: [
        if (more && failure == null)
          u.secondary(
            u.l('Load more payments', 'Onyesha malipo zaidi'),
            onPressed: loading ? null : () => load(append: true),
          ),
      ],
    );
  }
}
