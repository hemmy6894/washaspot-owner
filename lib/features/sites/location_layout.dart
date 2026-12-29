import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/app_controller.dart';
import '../../core/data/owner_repositories.dart';
import '../../shared/widgets/owner_layout.dart';
import '../../shared/widgets/owner_navigation.dart';
export '../../shared/widgets/owner_layout.dart'
    show white, foam, deep, bold, heavy, reg;

class LocationLayout extends OwnerLayout {
  LocationLayout(super.context);
  String get online => l('Online', 'Mtandaoni');
  String get setup => l('Set up guest Wi-Fi', 'Weka Wi-Fi ya wageni');
  String get routerDetail => l('Back to router', 'Rudi kwenye ruta');
  String get sites => l('Locations', 'Maeneo');
  String get history => l('Action history', 'Historia ya hatua');
  String get controls => l('Router controls', 'Udhibiti wa ruta');
  String get connected => l('Connected customers', 'Wateja waliounganishwa');
  String get private => l('Private connection', 'Muunganisho binafsi');
  String get aps => l('Access points', 'Vifaa vya Wi-Fi');
  String get verified => l('Verified', 'Imethibitishwa');
  String get review => l('Review request', 'Kagua ombi');
  String get cancel => l('Cancel', 'Ghairi');
  String get retry => l('Try again', 'Jaribu tena');
  String get later => l('Not checked', 'Bado');
  String get check => l('Check status', 'Angalia hali');
  Widget h(String title, [String? more]) => lane([
    Expanded(child: fit(txt(title, 19, ink, heavy))),
    if (more != null) ...[sp(5), txt(more, 13, accent, bold)],
  ]);
  String get unavailable => l('Not reported', 'Hakuna taarifa');
  String lastSeen(DateTime? date) {
    if (date == null) return unavailable;
    final elapsed = DateTime.now().difference(date);
    if (elapsed.inMinutes < 1) return l('Just now', 'Sasa hivi');
    if (elapsed.inHours < 1) {
      return l(
        '${elapsed.inMinutes} min ago',
        'Dakika ${elapsed.inMinutes} zilizopita',
      );
    }
    if (elapsed.inDays < 1) {
      return l('${elapsed.inHours} h ago', 'Saa ${elapsed.inHours} zilizopita');
    }
    return date.toLocal().toIso8601String().split('T').first;
  }

  Widget tap(Widget child, VoidCallback? action, {String? label}) {
    if (action == null) return child;
    final button = Semantics(
      button: true,
      child: InkWell(
        onTap: action,
        borderRadius: BorderRadius.circular(16),
        child: child,
      ),
    );
    return label == null ? button : Tooltip(message: label, child: button);
  }

  Widget heroPage(
    String title,
    String sub,
    List<Widget> body, {
    String? parent,
    IconData? icon,
    VoidCallback? action,
    String? label,
    Future<void> Function()? refresh,
  }) {
    final app = context.watch<AppController>();
    final top = MediaQuery.paddingOf(context).top;
    final height =
        200 +
        top +
        (MediaQuery.textScalerOf(context).scale(31) - 31).clamp(0, 80);
    final content = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      children: [
        Stack(
          children: [
            panorama(h: height),
            pad(
              col([
                gap(top + 16.5),
                lane([
                  if (parent != null) ...[
                    tap(
                      SizedBox(
                        height: 48,
                        child: ico(Icons.arrow_back_rounded, 25, white),
                      ),
                      () => Navigator.maybePop(context),
                      label: MaterialLocalizations.of(context)
                          .backButtonTooltip,
                    ),
                    sp(12),
                  ] else ...[
                    disc(
                      Icons.wifi_rounded,
                      d: 34,
                      fill: foam,
                      tint: deep,
                      r: 11,
                    ),
                    sp(9),
                  ],
                  Expanded(
                    child: fit(
                      txt(
                        parent ?? 'WashaSpot',
                        parent != null ? 16 : 20,
                        white,
                        bold,
                      ),
                    ),
                  ),
                  tap(
                    SizedBox(
                      height: 48,
                      child: Center(
                        child: icon != null
                            ? disc(
                                icon,
                                d: 35,
                                tint: white,
                                fill: white.withAlpha(36),
                                r: 12,
                              )
                            : disc(
                                Icons.person_outline_rounded,
                                d: 35,
                                tint: deep,
                                fill: foam,
                                r: 18,
                              ),
                      ),
                    ),
                    action,
                    label: label,
                  ),
                ]),
                gap(13.5),
                fit(txt(title, 31, white, heavy)),
                gap(2),
                fit(txt(sub, 15, foam)),
              ]),
              19,
            ),
            pad(col([gap(height - 33), ...body, gap(20)]), 16),
          ],
        ),
      ],
    );
    final screen = refresh == null
        ? content
        : RefreshIndicator(onRefresh: refresh, child: content);
    if (parent == null) return screen;
    return Scaffold(
      body: screen,
      bottomNavigationBar: OwnerNavigation(context)
          .buildBar(app.hasSubscriptionAccess, (i) {
            final nav = Navigator.of(context);
            if (i == 1) {
              nav.maybePop();
              return;
            }
            nav.popUntil((route) => route.isFirst);
            app.requestTab(i);
          }, 1),
    );
  }

  Widget score(IconData icon, String value, String label) => Expanded(
    child: col([
      ico(icon, 21),
      gap(6),
      fit(txt(value, 23, ink, heavy)),
      gap(2),
      fit(txt(label, 13, muted)),
    ], align: CrossAxisAlignment.center),
  );
  Widget scores(String routers, String ap, String guests) => box(
    lane([
      score(Icons.router_outlined, routers, l('Routers', 'Ruta')),
      Container(width: 1, height: 49, color: border),
      score(Icons.wifi_rounded, ap, l('Access points', 'Vifaa')),
      Container(width: 1, height: 49, color: border),
      score(Icons.people_alt_outlined, guests, l('Online now', 'Mtandaoni')),
    ]),
    x: 8,
    y: 15,
  );
  Widget item(
    IconData icon,
    String name,
    String detail, {
    String? status,
    int level = 0,
    bool arrow = true,
    bool red = false,
    VoidCallback? onTap,
  }) => tap(
    pad(
      lane([
        disc(
          icon,
          d: 40,
          tint: red
              ? v.danger
              : level == 1
              ? v.warning
              : null,
          fill: red
              ? v.dangerSurface
              : level == 1
              ? v.warningSurface
              : null,
        ),
        sp(12),
        Expanded(
          child: col([
            fit(txt(name, 16, red ? v.danger : ink, bold)),
            gap(4),
            fit(txt(detail, 13, muted, reg)),
          ]),
        ),
        if (status != null) ...[
          sp(5),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * .31,
            ),
            child: fit(badge(status, type: level)),
          ),
        ],
        if (arrow) ...[sp(5), ico(Icons.chevron_right_rounded, 19, muted)],
      ]),
      0,
      15,
    ),
    onTap,
  );
  Widget group(List<Widget> items) => box(
    col([
      for (final (i, w) in items.indexed) ...[if (i > 0) line(), w],
    ]),
    x: 15,
    y: 0,
  );
  Widget field(
    String label,
    TextEditingController controller, {
    IconData? icon,
    bool enabled = true,
    String? hint,
    bool obscure = false,
    int? limit,
    TextInputType? keyboardType,
  }) => col([
    txt(label, 14, ink, bold),
    gap(7),
    TextField(
      controller: controller,
      enabled: enabled,
      maxLength: limit,
      keyboardType: keyboardType,
      autocorrect: false,
      enableSuggestions: false,
      obscureText: obscure,
      style: TextStyle(fontSize: 16, color: ink, letterSpacing: 0),
      decoration: decoration(icon, hint),
    ),
    gap(17),
  ]);
  InputDecoration decoration([IconData? icon, String? hint]) => InputDecoration(
    counterText: '',
    filled: true,
    fillColor: surface,
    hintText: hint,
    prefixIcon: icon == null ? null : ico(icon, 19, muted),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: border.withAlpha(173)),
    ),
  );
  Widget dropdown(
    String label,
    String? value,
    Map<String, String> values,
    ValueChanged<String?>? onChanged, {
    IconData? icon,
  }) => col([
    txt(label, 14, ink, bold),
    gap(7),
    DropdownButtonFormField<String>(
      isExpanded: true,
      decoration: decoration(icon),
      initialValue: value,
      items: [
        for (final pair in values.entries)
          DropdownMenuItem(
            value: pair.key,
            child: fit(txt(pair.value, 16, ink, reg)),
          ),
      ],
      onChanged: onChanged,
    ),
    gap(17),
  ]);
  Widget note(IconData icon, String text, {bool warn = false}) => lane([
    ico(icon, 19, warn ? v.warning : muted),
    sp(9),
    Expanded(child: txt(text, 14, warn ? v.warning : muted, reg)),
  ], align: CrossAxisAlignment.start);
  Widget banner(IconData icon, String name, String desc, {bool warn = false}) =>
      box(
        lane([
          disc(icon, d: 39, fill: surface, tint: warn ? v.warning : accent),
          sp(12),
          Expanded(
            child: col([
              txt(name, 16, warn ? v.warning : accent, bold),
              gap(4),
              txt(desc, 14, ink, reg),
            ]),
          ),
        ], align: CrossAxisAlignment.start),
        fill: warn ? v.warningSurface : mint,
        shadow: false,
        x: 14,
        y: 16,
        r: 17,
      );
  Widget contextRow(String name) => pad(
    lane([
      ico(Icons.place_outlined, 18),
      sp(5),
      Expanded(child: fit(txt(name, 15, muted, bold))),
    ]),
    2,
  );
  Widget error(Object? error, {VoidCallback? retryAction}) => box(
    col([
      txt(
        strings.text(
          error is OwnerRepositoryException
              ? error.messageKey
              : 'apiRequestFailed',
        ),
        15,
        v.danger,
      ),
      if (retryAction != null)
        TextButton(
          style: TextButton.styleFrom(foregroundColor: accent),
          onPressed: retryAction,
          child: Text(retry),
        ),
    ]),
  );
  Widget progress(int number, String caption) => col([
    lane([
      txt(
        l('Step $number of 4', 'Hatua ya $number kati ya 4'),
        14,
        accent,
        bold,
      ),
      sp(12),
      Expanded(
        child: Align(
          alignment: Alignment.centerRight,
          child: fit(txt(caption, 14, muted)),
        ),
      ),
    ]),
    gap(12),
    lane([
      for (int i = 0; i < 4; i++) ...[
        if (i > 0) sp(6),
        Expanded(
          child: Container(
            height: 5,
            decoration: BoxDecoration(
              color: i < number ? accent : border,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
      ],
    ]),
    gap(27),
  ]);
  Widget sheet(String title, List<Widget> parts, {bool busy = false}) =>
      Material(
        color: surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        child: SizedBox(
          width: double.infinity,
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                21,
                12,
                21,
                24 + MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: col([
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: border,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ),
                gap(12),
                lane([
                  Expanded(child: fit(txt(title, 23, ink, heavy))),
                  sp(10),
                  CloseButton(
                    onPressed: () {
                      if (!busy) Navigator.maybePop(context);
                    },
                  ),
                ]),
                gap(12),
                ...parts,
              ]),
            ),
          ),
        ),
      );
  Widget instruction(int i, String text) => pad(
    lane([
      Container(
        alignment: Alignment.center,
        width: 29,
        height: 29,
        decoration: BoxDecoration(color: mint, shape: BoxShape.circle),
        child: txt('$i', 14, accent, bold),
      ),
      sp(12),
      Expanded(child: txt(text, 15, ink, reg)),
    ]),
    0,
    9,
  );
  String day(DateTime? value) {
    if (value == null) return unavailable;
    final now = DateTime.now(), d = DateUtils.dateOnly(value.toLocal());
    if (DateUtils.isSameDay(d, now)) return l('Today', 'Leo');
    if (DateUtils.isSameDay(d, DateTime(now.year, now.month, now.day - 1))) {
      return l('Yesterday', 'Jana');
    }
    return d.toIso8601String().split('T').first;
  }

  String clock(DateTime? value) => value == null
      ? unavailable
      : value.toLocal().toIso8601String().substring(11, 16);
  String device(String? type) => switch (type) {
    'MIKROTIK_ROUTEROS' => 'MikroTik',
    'OTHER' => l('Other', 'Nyingine'),
    _ => type ?? l('Access point', 'Kifaa cha Wi-Fi'),
  };
  Widget routerItem(OwnerRouter router, VoidCallback open) {
    final reporting = router.reporting == true || router.status == 'ONLINE';
    final offline = router.status == 'UNREACHABLE';
    return item(
      Icons.router_outlined,
      router.displayName,
      router.model ?? 'MikroTik',
      status: offline
          ? l('Offline', 'Haipo')
          : reporting
          ? online
          : l('Saved', 'Imesajiliwa'),
      level: offline ? 1 : 0,
      onTap: open,
    );
  }

  Widget apItem(
    OwnerAccessPoint ap,
    VoidCallback open, {
    bool showAge = false,
  }) {
    final offline = ap.status == 'OFFLINE', live = ap.status == 'ONLINE';
    return item(
      Icons.wifi_rounded,
      ap.name,
      showAge && ap.lastSeenAt != null
          ? lastSeen(ap.lastSeenAt)
          : device(ap.deviceType),
      status: offline
          ? l('Offline', 'Haipo')
          : live
          ? online
          : l('Saved', 'Imesajiliwa'),
      level: offline ? 1 : 0,
      onTap: open,
    );
  }
}
