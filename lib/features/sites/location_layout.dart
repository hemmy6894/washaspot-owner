import 'package:material_ui/material_ui.dart';

import '../../core/data/owner_repositories.dart';
import '../../shared/widgets/workspace_layout.dart';
import '../../shared/widgets/owner_layout.dart';

export '../../shared/widgets/owner_layout.dart'
    show white, foam, deep, bold, heavy, reg;

class LocationLayout extends WorkspaceLayout {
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

  String get later => l('Not checked', 'Bado');
  String get check => l('Check status', 'Angalia hali');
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
