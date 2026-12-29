import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/data/owner_repositories.dart';
import '../sales_display.dart';
import 'payment_detail_page.dart';

class GuestPaymentActivityPage extends StatefulWidget {
  const GuestPaymentActivityPage({super.key});
  @override
  State<GuestPaymentActivityPage> createState() => _ActivityState();
}

class _ActivityState extends State<GuestPaymentActivityPage> {
  static const filters = [null, 'CONFIRMED', 'PENDING', 'FAILED'];
  int selected = 0, page = 0, revision = 0;
  bool loading = false, more = false;
  Object? failure;
  final sales = <String, OwnerGuestSale>{};
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load({bool append = false, int? filter}) async {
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
        status: filters[selected],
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
          Expanded(child: u.txt(u.all, 15, u.muted)),
          u.tap(
            u.ico(Icons.refresh_rounded),
            load,
            label: u.l('Refresh', 'Onyesha upya'),
          ),
        ]),
        u.gap(19),
        u.pick(
          [u.l('All', 'Yote'), for (final f in filters.skip(1)) u.label(f!)],
          selected,
          (i) => load(filter: i),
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
        if (selected == 2 && sales.isNotEmpty)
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
