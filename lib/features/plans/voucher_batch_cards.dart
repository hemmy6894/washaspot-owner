import 'package:material_ui/material_ui.dart';

import '../../core/data/owner_repositories.dart';
import 'plan_display.dart';
import 'plan_layout.dart';
export 'plan_layout.dart';

class VoucherLayout extends PlanLayout {
  VoucherLayout(super.context);
  String label(String name, int count) =>
      l('$name  ·  $count vouchers', '$name  ·  Vocha $count');
  Widget quantities(int selected, ValueChanged<int>? change) => lane([
    for (final (i, n) in OwnerVoucherBatch.sizes.indexed) ...[
      if (i > 0) sp(7),
      Expanded(
        child: Semantics(
          selected: n == selected,
          child: tap(
            box(
              Center(
                child: fit(txt('$n', 15, n == selected ? white : ink, bold)),
              ),
              x: 6,
              y: 12,
              r: 13,
              shadow: false,
              fill: n == selected ? c.primary : null,
            ),
            change == null ? null : () => change(n),
          ),
        ),
      ),
    ],
  ]);
  Widget usage(OwnerVoucherBatch b, {double height = 7}) => ClipRRect(
    borderRadius: BorderRadius.circular(8),
    child: LinearProgressIndicator(
      value: (b.redeemedCount! / b.voucherCount).clamp(0, 1),
      color: accent,
      backgroundColor: mint,
      minHeight: height,
    ),
  );
  Widget recent(
    OwnerVoucherBatch b,
    String site,
    String name,
    VoidCallback? open,
  ) {
    final date = b.createdAt == null
        ? voucherBatchReference(b.batchId)
        : when(b.createdAt);
    final used = b.redeemedCount, count = b.voucherCount;
    return tap(
      box(
        col([
          lane([
            disc(Icons.confirmation_number_outlined, d: 42),
            sp(12),
            Expanded(
              child: col([
                fit(txt(name, 17, ink, bold)),
                gap(4),
                fit(txt('$site  ·  $date', 13, muted)),
              ]),
            ),
            ico(Icons.chevron_right_rounded, 21, muted),
          ]),
          if (b.isReady) ...[
            if (used != null) ...[gap(16), usage(b)],
            gap(10),
            lane([
              Expanded(
                child: txt(
                  used == null ? '—' : l('$used used', 'Zimetumika $used'),
                  14,
                  ink,
                  bold,
                ),
              ),
              txt(l('$count issued', 'Jumla $count'), 14, muted),
            ]),
          ] else ...[
            gap(10),
            Align(
              alignment: Alignment.centerLeft,
              child: b.status == 'FAILED'
                  ? badge(l('Failed', 'Imeshindikana'), type: 2)
                  : badge(l('Pending', 'Inasubiri'), type: 1),
            ),
          ],
        ]),
        y: 15,
        x: 15,
      ),
      open,
    );
  }

  Widget ticket(
    String network,
    String site,
    String plan,
    String price,
    String duration,
  ) => box(
    col([
      lane([
        disc(Icons.wifi_rounded, d: 36, r: 12, fill: foam, tint: deep),
        sp(11),
        Expanded(child: fit(txt(network, 16, white, heavy))),
        sp(8),
        Flexible(child: fit(txt(site, 13, foam, bold))),
      ]),
      gap(18),
      lane([
        Expanded(child: fit(txt(plan, 18, white, bold))),
        txt(price, 18, white, heavy),
      ]),
      gap(17),
      lane([
        for (int i = 0; i < 24; i++)
          Expanded(
            child: pad(Container(height: 1.5, color: foam.withAlpha(159)), 2),
          ),
      ]),
      gap(19),
      lane([
        Expanded(
          child: col([
            txt(l('Sample code', 'Mfano wa msimbo'), 14, foam),
            gap(4),
            fit(
              Text(
                'DEMO1234',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: heavy,
                  color: white,
                  letterSpacing: 2,
                ),
              ),
            ),
            gap(5),
            txt(duration, 15, foam, bold),
          ]),
        ),
        sp(10),
        box(
          ico(Icons.qr_code_2_rounded, 70, deep),
          x: 6,
          y: 6,
          r: 12,
          fill: white,
          shadow: false,
        ),
      ]),
    ]),
    fill: deep,
    x: 20,
    y: 21,
  );
  Widget pdf(int pages) => box(
    lane([
      SizedBox(
        width: 114,
        child: box(
          col([
            for (int i = 0; i < 3; i++) ...[
              if (i > 0) gap(6),
              lane([
                for (int j = 0; j < 2; j++) ...[
                  if (j > 0) sp(6),
                  box(
                    lane([ico(Icons.wifi, 12), sp(3), ico(Icons.qr_code, 16)]),
                    x: 5,
                    y: 6,
                    r: 4,
                    fill: mint,
                    shadow: false,
                  ),
                ],
              ]),
            ],
          ]),
          x: 9,
          y: 9,
          r: 8,
          fill: surface,
          stroke: border,
          shadow: false,
        ),
      ),
      sp(17),
      Expanded(
        child: col([
          txt('PDF  ·  A4', 20, ink, heavy),
          gap(8),
          txt(l('6 per page', '6 kwa ukurasa'), 14, muted),
          gap(5),
          txt(l('$pages pages', 'Kurasa $pages'), 14, muted),
        ]),
      ),
    ]),
  );
}
