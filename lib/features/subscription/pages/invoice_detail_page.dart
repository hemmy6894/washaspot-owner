import 'package:material_ui/material_ui.dart';

import '../../../core/data/owner_repositories.dart';
import '../billing_layout.dart';
import '../widgets/renewal_payment_sheet.dart';

class InvoiceDetailPage extends StatelessWidget {
  const InvoiceDetailPage({super.key, required this.invoice});
  final OwnerInvoice invoice;
  @override
  Widget build(BuildContext context) =>
      _InvoiceLayout(context).details(invoice);
}

class _InvoiceLayout extends BillingLayout {
  _InvoiceLayout(super.context);
  Future<void> renew(OwnerInvoice invoice) async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RenewalPaymentSheet(invoice: invoice),
    );
    if (confirmed == true && context.mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  Widget details(OwnerInvoice invoice) {
    final paid = invoice.status == 'CONFIRMED';
    return page(
      l('Invoice details', 'Maelezo ya ankara'),
      [
        box(
          col([
            lane([
              disc(Icons.receipt_long_outlined, d: 46),
              sp(13),
              Expanded(
                child: col([
                  txt(business, 18, ink, bold),
                  SelectableText(
                    '#${invoice.invoiceId}',
                    style: TextStyle(fontSize: 14, color: muted),
                  ),
                ]),
              ),
              badge(invoiceState(invoice), type: paid ? 0 : 1),
            ]),
            gap(24),
            line(),
            gap(5),
            detail(l('Invoice month', 'Mwezi'), month(invoice.issuedAt)),
            gap(12),
            lane(
              List.generate(
                36,
                (i) => Expanded(
                  child: pad(Container(height: 1.5, color: border), 2),
                ),
              ),
            ),
            gap(20),
            txt(
              paid
                  ? l('Amount paid', 'Kiasi kilicholipwa')
                  : l('Amount due', 'Kiasi cha kulipa'),
              14,
              muted,
            ),
            gap(6),
            fit(txt(money(invoice.currency, invoice.amount), 29, ink, heavy)),
          ]),
          x: 18,
          y: 23,
        ),
      ],
      actions: [
        if (const {
          'PENDING',
          'UNPAID',
          'FAILED',
          'RECONCILIATION_REQUIRED',
        }.contains(invoice.status))
          primary(
            l('Renew subscription', 'Lipia usajili'),
            arrow: true,
            onPressed: () => renew(invoice),
          ),
      ],
    );
  }
}
