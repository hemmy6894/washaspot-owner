import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data/owner_repositories.dart';
import '../../shared/widgets/workspace_layout.dart';
import '../../shared/widgets/owner_layout.dart';
import 'plan_duration.dart';
export '../../shared/widgets/owner_layout.dart'
    show white, foam, deep, bold, heavy, reg;

class PlanLayout extends WorkspaceLayout {
  PlanLayout(super.context);
  @override
  InputDecoration decoration([IconData? icon, String? hint]) => super
      .decoration(icon, hint)
      .copyWith(
        constraints: const BoxConstraints(minHeight: 53),
        prefixStyle: TextStyle(color: ink, fontSize: 16, fontWeight: reg),
      );
  @override
  Widget get dropdownIcon => ico(Icons.keyboard_arrow_down_rounded, 20, muted);

  String get plans => l('Wi-Fi plans', 'Vifurushi vya Wi-Fi');
  String get vouchers => l('Voucher batches', 'Makundi ya vocha');
  String get add => l('Create a plan', 'Unda kifurushi');
  String get speed => l('Speed settings', 'Mipangilio ya kasi');
  String get loc => l('Location', 'Eneo');
  String get plan => l('Plan', 'Kifurushi');
  String get profile => l('Speed profile', 'Aina ya kasi');
  String get home => l('Back to plans', 'Rudi kwenye vifurushi');
  String get cancel => l('Cancel', 'Ghairi');
  String get check => l('Check status', 'Angalia hali');
  String get printLabel => l('Print or export', 'Chapisha au pakua');
  String get priceLabel => l('Price per pass', 'Bei ya kifurushi');
  String get edit => l('Edit plan', 'Hariri kifurushi');
  String get batch => l('Batch details', 'Maelezo ya kundi');
  String get duration => l('Duration', 'Muda');
  String get loading => l('Loading…', 'Inapakia…');
  String money(int? amount, [String? currency]) => amount == null
      ? '—'
      : '${currency ?? 'TZS'} ${NumberFormat('#,##0', 'en').format(amount)}';
  String price(OwnerWifiPlan? plan) => money(plan?.priceAmount, plan?.currency);
  String when(DateTime? ts, {bool time = false}) {
    if (ts == null) return '—';
    final d = ts.toLocal(), now = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    final day = DateUtils.isSameDay(d, now)
        ? l('Today', 'Leo')
        : DateUtils.isSameDay(d, DateTime(now.year, now.month, now.day - 1))
        ? l('Yesterday', 'Jana')
        : '${two(d.day)}/${two(d.month)}/${d.year}';
    return time ? '$day  ·  ${two(d.hour)}:${two(d.minute)}' : day;
  }

  String period(int seconds, String name) => seconds > 0
      ? PlanDuration.fromSeconds(seconds, name: name).label(strings)
      : '—';
  IconData icon(int seconds) => seconds < 3600
      ? Icons.bolt_rounded
      : seconds <= 86400
      ? Icons.wb_sunny_outlined
      : Icons.calendar_month_outlined;
  Widget marker(String s, IconData i) => lane([
    ico(i, 18, muted),
    sp(6),
    Expanded(child: fit(txt(s, 15, muted, bold))),
  ]);
  Widget rows(List<(String, String)> pairs) => box(
    col([
      for (final (i, p) in pairs.indexed) ...[
        if (i != 0) line(),
        detail(p.$1, p.$2),
      ],
    ]),
    y: 2,
    x: 16,
  );
  Widget selector(
    String label,
    String value,
    IconData icon,
    VoidCallback? open,
  ) => col([
    txt(label, 14, ink, bold),
    gap(7),
    tap(
      box(
        lane([
          ico(icon, 19, muted),
          sp(10),
          Expanded(child: fit(txt(value, 16, ink, reg))),
          if (open != null) ico(Icons.keyboard_arrow_down_rounded, 20, muted),
        ]),
        x: 14,
        y: 15,
        r: 14,
        shadow: false,
      ),
      open,
      label: label,
    ),
    gap(17),
  ]);
  Widget input(
    String label,
    TextEditingController ctrl,
    IconData icon, {
    String? prefix,
    String? suffix,
    bool enabled = true,
    TextInputType? keyboard,
    ValueChanged<String>? changed,
  }) => col([
    txt(label, 14, ink, bold),
    gap(7),
    TextField(
      enabled: enabled,
      controller: ctrl,
      keyboardType: keyboard,
      onChanged: changed,
      style: TextStyle(fontSize: 16, color: ink, letterSpacing: 0),
      decoration: decoration(icon)
          .copyWith(prefixText: prefix, suffixText: suffix),
    ),
    gap(17),
  ]);
  Widget waiting() => const Center(child: CircularProgressIndicator());
  Widget issue(String key) => pad(txt(strings.text(key), 15, v.danger), 0, 12);
  List<Widget> summary({
    required String location,
    String? wifi,
    required String name,
    required String amount,
    required String period,
    required int seconds,
    String? speed,
    bool? enabled,
    bool live = false,
  }) => [
    marker(
      [location, if (wifi != null && wifi.isNotEmpty) wifi].join('  ·  '),
      Icons.place_outlined,
    ),
    gap(20),
    if (live) ...[
      banner(
        Icons.done_rounded,
        l('Available to guests', 'Kinapatikana kwa wageni'),
        l(
          'Guests can now choose this plan.',
          'Wageni wanaweza kuchagua kifurushi hiki.',
        ),
      ),
      gap(16),
    ],
    box(
      col([
        lane([
          disc(icon(seconds), fill: surface, d: 42),
          sp(12),
          Expanded(child: fit(txt(name, 20, ink, heavy))),
          if (enabled != null)
            badge(
              enabled
                  ? l('Published', 'Inapatikana')
                  : l('Inactive', 'Hakipatikani'),
              type: enabled ? 0 : 1,
            ),
        ]),
        gap(21),
        lane([
          Expanded(child: fit(txt(amount, 28, accent, heavy))),
          sp(6),
          Flexible(child: fit(txt(period, 16, ink, bold))),
        ]),
      ]),
      fill: mint,
    ),
    gap(17),
    rows([
      (loc, location),
      (l('Starts', 'Mwanzo'), l('First sign-in', 'Mara ya kwanza')),
      (l('Speed', 'Kasi'), speed ?? l('Default', 'Kasi ya kawaida')),
    ]),
    gap(19),
    note(
      Icons.schedule,
      l(
        'Time keeps running after sign-out.',
        'Muda unaendelea hata mgeni akitoka.',
      ),
    ),
  ];
}
