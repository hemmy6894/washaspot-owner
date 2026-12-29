import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/data/owner_repositories.dart';
import '../sales_display.dart';

class PaymentDetailPage extends StatefulWidget {
  const PaymentDetailPage({
    super.key,
    required this.saleId,
    this.fromSales = false,
  });
  final String saleId;
  final bool fromSales;
  @override
  State<PaymentDetailPage> createState() => _PaymentDetailState();
}

class _PaymentDetailState extends State<PaymentDetailPage> {
  late Future<OwnerGuestSale> sale;
  @override
  void initState() {
    super.initState();
    sale = context.read<SalesRepository>().fetchGuestSale(widget.saleId);
  }

  void check() => setState(() {
    sale = context.read<SalesRepository>().fetchGuestSale(widget.saleId);
  });
  void close() => Navigator.of(context).maybePop();

  Widget refund(SalesLayout u, String? value) {
    final returned = value == 'CONFIRMED';
    final (text, warn) = switch (value) {
      'CONFIRMED' => (u.l('Money returned', 'Fedha zimerudishwa'), false),
      'PENDING' || 'PROCESSING' || 'REQUESTED' || 'RECONCILIATION_REQUIRED' => (
        u.l('Awaiting confirmation', 'Yanasubiri uthibitisho'),
        true,
      ),
      'FAILED' ||
      'REJECTED' => (u.l('Refund failed', 'Marejesho yameshindikana'), true),
      'NONE' || 'NOT_REQUESTED' || 'NOT_REFUNDED' => (
        u.l('No confirmed refund', 'Hakuna marejesho yaliyothibitishwa'),
        false,
      ),
      _ => (u.none, true),
    };
    return u.banner(
      returned ? Icons.task_alt_rounded : Icons.replay_rounded,
      u.l('Refund', 'Marejesho'),
      text,
      warn: warn,
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<OwnerGuestSale>(
    future: sale,
    builder: (context, snapshot) {
      final u = SalesLayout(context);
      final title = u.l('Payment details', 'Taarifa za malipo');
      if (snapshot.hasError) {
        return u.block(snapshot.error, check, close, title: title);
      }
      final data = snapshot.data;
      if (data == null || snapshot.connectionState != ConnectionState.done) {
        return u.page(title, [
          const Center(child: CircularProgressIndicator()),
        ]);
      }
      final type = u.level(data.status);
      return u.page(
        title,
        [
          u.box(
            u.col([
              u.gap(6),
              Center(
                child: u.disc(
                  [
                    Icons.done_rounded,
                    Icons.schedule,
                    Icons.close_rounded,
                  ][type],
                  d: 58,
                  r: 29,
                  fill: [
                    u.v.successSurface,
                    u.v.warningSurface,
                    u.v.dangerSurface,
                  ][type],
                  tint: [u.v.success, u.v.warning, u.v.danger][type],
                ),
              ),
              u.gap(14),
              Center(
                child: u.fit(
                  u.txt(saleAmount(data), 32, u.ink, heavy, TextAlign.center),
                ),
              ),
              u.gap(9),
              Center(child: u.badge(u.label(data.status), type: type)),
              u.gap(8),
            ]),
          ),
          u.gap(18),
          u.group([
            u.detail(u.l('Location', 'Eneo'), data.siteName ?? u.none),
            u.detail(u.l('Plan', 'Kifurushi'), u.plan(data)),
            u.detail(u.l('Method', 'Njia'), u.method(data)),
            u.detail(
              u.l('Time', 'Muda'),
              data.createdAt == null && data.localTime == null
                  ? u.none
                  : '${u.day(data)}  ·  ${u.time(data)}',
            ),
            Tooltip(
              message: data.saleId,
              child: u.detail(
                u.l('Reference', 'Kumbukumbu'),
                u.reference(data),
              ),
            ),
          ]),
          u.gap(15),
          if (type == 0 || data.hasRefundActivity) refund(u, data.refundStatus),
          if (type != 0)
            u.note(
              Icons.info_outline_rounded,
              u.l(
                'Excluded from confirmed sales.',
                'Hayajumuishwi kwenye mauzo yaliyothibitishwa.',
              ),
              warn: true,
            ),
        ],
        actions: [
          u.primary(u.check, onPressed: check, ic: Icons.refresh_rounded),
          u.secondary(
            widget.fromSales ? u.back : u.paymentBack,
            onPressed: close,
          ),
        ],
      );
    },
  );
}
