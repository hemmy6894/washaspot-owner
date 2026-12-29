import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/data/owner_repositories.dart';
import '../billing_layout.dart';
import 'invoice_detail_page.dart';

class InvoicesPage extends StatefulWidget {
  const InvoicesPage({super.key});

  @override
  State<InvoicesPage> createState() => _InvoicesPageState();
}

class _InvoicesPageState extends State<InvoicesPage> {
  late Future<List<OwnerInvoice>> _invoices;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _invoices = context.read<SubscriptionRepository>().fetchInvoices();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<OwnerInvoice>>(
      future: _invoices,
      builder: (context, state) {
        final ui = _InvoicesLayout(context);
        final title = ui.l('Invoices', 'Ankara');
        if (!state.hasData) {
          return ui.readState(title, state, () => setState(_load));
        }
        if (state.requireData.isEmpty) {
          return ui.page(title, [
            ui.info(
              Icons.receipt_long_outlined,
              ui.strings.text('noInvoices'),
              ui.business,
            ),
          ]);
        }
        return ui.invoices(state.requireData);
      },
    );
  }
}

class _InvoicesLayout extends BillingLayout {
  _InvoicesLayout(super.context);
  void open(OwnerInvoice invoice) => Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => InvoiceDetailPage(invoice: invoice)),
  );
  Widget invoices(List<OwnerInvoice> items) => page(l('Invoices', 'Ankara'), [
    pad(txt(business, 16, muted, bold), 4),
    gap(17),
    box(
      col([
        for (final (i, item) in items.indexed) ...[
          if (i > 0) line(),
          InkWell(
            onTap: () => open(item),
            child: pad(
              lane([
                disc(
                  Icons.receipt_long_outlined,
                  d: 39,
                  tint: item.status != 'CONFIRMED' ? v.warning : null,
                  fill: item.status != 'CONFIRMED' ? v.warningSurface : null,
                ),
                sp(12),
                Expanded(
                  flex: 3,
                  child: col([
                    txt(month(item.issuedAt), 15, ink, bold),
                    gap(4),
                    Tooltip(
                      message: item.invoiceId,
                      child: txt(invoiceLabel(item.invoiceId), 13, muted),
                    ),
                  ]),
                ),
                Expanded(
                  flex: 2,
                  child: col([
                    fit(txt(money(item.currency, item.amount), 14, ink, bold)),
                    gap(4),
                    txt(
                      invoiceState(item),
                      13,
                      item.status != 'CONFIRMED' ? v.warning : accent,
                      bold,
                    ),
                  ], align: CrossAxisAlignment.end),
                ),
                sp(7),
                ico(Icons.chevron_right_rounded, 19, muted),
              ]),
              0,
              18,
            ),
          ),
        ],
      ]),
      x: 14,
      y: 2,
    ),
  ]);
}
