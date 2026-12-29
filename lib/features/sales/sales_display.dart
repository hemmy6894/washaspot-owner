import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data/owner_repositories.dart';
import '../../shared/widgets/workspace_layout.dart';
import '../../shared/widgets/owner_layout.dart';
import '../plans/plan_duration.dart';
export '../../shared/widgets/owner_layout.dart' show bold, heavy, reg, white;

String money(num amount, [String currency = 'TZS']) =>
    '$currency ${NumberFormat.decimalPattern('en').format(amount)}';
String saleAmount(OwnerGuestSale sale) => money(sale.amount, sale.currency);

bool denied(Object? error) =>
    error is OwnerRepositoryException && error.messageKey == 'permissionDenied';

class SalesLayout extends WorkspaceLayout {
  SalesLayout(super.context);
  @override
  Widget detail(String a, String b, {bool strong = false}) => pad(
    lane([
      Expanded(child: txt(a, 14, muted)),
      sp(8),
      Flexible(child: fit(txt(b, strong ? 17 : 15, ink, bold))),
    ]),
    0,
    15,
  );

  @override
  Widget page(
    String title,
    List<Widget> body, {
    List<Widget> actions = const [],
    VoidCallback? onBack,
    Widget? trailing,
  }) => super.page(
    title,
    [gap(8), ...body],
    actions: actions,
    onBack: onBack,
    trailing: trailing,
  );

  String get sales => l('Wi-Fi sales', 'Mauzo ya Wi-Fi');
  String get payments => l('Payments', 'Malipo');
  String get reports => l('Reports and exports', 'Ripoti na upakuaji');
  String get all => l('All locations', 'Maeneo yote');
  String get today => l('Today', 'Leo');
  String get check => l('Check status', 'Angalia hali');
  String get back => l('Back to sales', 'Rudi kwenye mauzo');
  String get paymentBack => l('Back to payments', 'Rudi kwenye malipo');
  String get none => l('Not reported', 'Hakuna taarifa');
  String method(OwnerGuestSale sale) => switch (sale.paymentMethod) {
    'VOUCHER' => l('Voucher', 'Vocha'),
    'MOBILE_MONEY' => l('Mobile money', 'Malipo kwa simu'),
    _ => none,
  };
  String label(String state) => switch (state) {
    'CONFIRMED' => l('Confirmed', 'Yamethibitishwa'),
    'PENDING' => l('Pending', 'Yanasubiri'),
    'FAILED' => l('Failed', 'Yameshindikana'),
    _ => l('Unverified', 'Hayajathibitishwa'),
  };
  int level(String state) => switch (state) {
    'CONFIRMED' => 0,
    'FAILED' => 2,
    _ => 1,
  };
  String reference(OwnerGuestSale sale) {
    final id = sale.saleId;
    final compact = id.replaceAll('-', '');
    return compact.length > 12
        ? 'WS-${compact.substring(compact.length - 10).toUpperCase()}'
        : id;
  }

  String plan(OwnerGuestSale sale) {
    final name = sale.packageName?.trim() ?? '';
    final seconds = sale.durationSeconds;
    if (seconds == null || seconds <= 0) {
      return name.isEmpty ? reference(sale) : name;
    }
    final period = PlanDuration.fromSeconds(seconds, name: name);
    if (name.isNotEmpty && !period.matchesName(name)) return name;
    final n = period.count;
    return switch (period.unit) {
      PlanUnit.hour => l('$n-hour pass', 'Kifurushi cha saa $n'),
      PlanUnit.day => l('$n-day pass', 'Kifurushi cha siku $n'),
      _ => period.label(strings),
    };
  }

  DateTime? _time(OwnerGuestSale sale) =>
      sale.localTime ?? sale.createdAt?.toLocal();
  String _two(int n) => n.toString().padLeft(2, '0');
  String time(OwnerGuestSale sale) {
    final value = _time(sale);
    return value == null ? none : '${_two(value.hour)}:${_two(value.minute)}';
  }

  String day(OwnerGuestSale sale) {
    final value = _time(sale);
    if (value == null) return none;
    final businessDay =
        DateTime.tryParse(sale.businessDate ?? '') ?? DateTime.now();
    return DateUtils.isSameDay(value, businessDay)
        ? today
        : '${_two(value.day)}/${_two(value.month)}/${value.year}';
  }

  Widget transaction(OwnerGuestSale sale, VoidCallback open) {
    final state = level(sale.status);
    return tap(
      pad(
        lane([
          disc(
            switch (sale.paymentMethod) {
              'VOUCHER' => Icons.confirmation_number_outlined,
              'MOBILE_MONEY' => Icons.phone_android_rounded,
              _ => Icons.receipt_long_outlined,
            },
            d: 37,
            r: 12,
          ),
          sp(11),
          Expanded(
            child: col([
              fit(txt(plan(sale), 16, ink, bold)),
              gap(5),
              fit(txt('${method(sale)}  ·  ${time(sale)}', 13, muted, reg)),
              if (sale.hasRefundActivity) ...[
                gap(5),
                fit(
                  txt(
                    switch (sale.refundStatus) {
                      'CONFIRMED' => l('Refunded', 'Fedha zimerudishwa'),
                      'FAILED' || 'REJECTED' => l(
                        'Refund failed',
                        'Marejesho yameshindikana',
                      ),
                      _ => l('Refund pending', 'Marejesho yanasubiri'),
                    },
                    13,
                    sale.refundStatus == 'CONFIRMED' ? accent : v.warning,
                    bold,
                  ),
                ),
              ],
            ]),
          ),
          sp(7),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * .31,
            ),
            child: col([
              fit(txt(saleAmount(sale), 15, ink, bold)),
              gap(4),
              fit(
                txt(
                  label(sale.status),
                  12,
                  [v.success, v.warning, v.danger][state],
                  bold,
                ),
              ),
            ], align: CrossAxisAlignment.end),
          ),
          sp(5),
          ico(Icons.chevron_right_rounded, 18, muted),
        ]),
        0,
        13,
      ),
      open,
    );
  }

  Widget pick(List<String> choices, int active, ValueChanged<int>? change) =>
      lane([
        for (final (i, label) in choices.indexed) ...[
          if (i != 0) sp(6),
          Expanded(
            flex: i == 0 && choices.length > 2 ? 5 : 10,
            child: Semantics(
              selected: active == i,
              child: tap(
                box(
                  Center(
                    child: fit(
                      txt(label, 14, active == i ? c.onPrimary : ink, bold),
                    ),
                  ),
                  fill: active == i ? c.primary : null,
                  r: 16,
                  x: 6,
                  y: 11,
                  shadow: false,
                ),
                change == null ? null : () => change(i),
              ),
            ),
          ),
        ],
      ]);
  Widget block(
    Object? error,
    VoidCallback reload,
    VoidCallback close, {
    bool home = false,
    String? title,
  }) {
    final locked = denied(error);
    return page(
      title ?? (locked || home ? sales : payments),
      [
        gap(89),
        Center(
          child: disc(
            locked ? Icons.lock_outline_rounded : Icons.wifi_off_rounded,
            d: 70,
            r: 35,
          ),
        ),
        gap(21),
        txt(
          locked
              ? l('Access restricted', 'Huna ruhusa')
              : l('Could not load payments', 'Malipo hayajapakiwa'),
          23,
          ink,
          heavy,
          TextAlign.center,
        ),
        gap(11),
        txt(
          locked
              ? l(
                  'Ask the owner for access to sales.',
                  'Omba ruhusa ya kuona mauzo kwa mmiliki.',
                )
              : l(
                  'Check your connection and try again.',
                  'Kagua intaneti yako kisha jaribu tena.',
                ),
          16,
          muted,
          reg,
          TextAlign.center,
        ),
      ],
      onBack: close,
      actions: [
        if (!locked)
          primary(retry, onPressed: reload, ic: Icons.refresh_rounded),
        secondary(
          home
              ? l('Back to dashboard', 'Rudi mwanzo')
              : title != null
              ? paymentBack
              : back,
          onPressed: close,
        ),
      ],
    );
  }
}
