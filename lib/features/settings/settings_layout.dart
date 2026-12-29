import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/app_controller.dart';
import '../../shared/widgets/workspace_layout.dart';
import '../../shared/widgets/owner_layout.dart';
import '../../core/data/owner_repositories.dart';
export '../../core/data/owner_repositories.dart';
export '../../shared/widgets/owner_layout.dart'
    show heavy, reg, bold, white, foam, deep;
export '../../app/app_controller.dart';

String settingsKey() => List.generate(
  16,
  (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
).join();
final _random = Random.secure();
void requireReply(bool condition) {
  if (!condition) throw const OwnerRepositoryException('invalidApiResponse');
}

List<String> settingStrings(Object? data) =>
    data is List ? data.whereType<String>().toList() : [];
typedef RecordData = Map<String, Object?>;

class SettingsLayout extends WorkspaceLayout {
  SettingsLayout(super.context) {
    profile = context.watch<AppController>().owner;
    sw = strings.locale.languageCode == 'sw';
  }
  late final OwnerProfile? profile;
  @override
  late final bool sw;
  bool get showNetworkTools =>
      canManage || profile?.roles.contains('NETWORK_OPERATOR') == true;
  bool get canManage => profile?.roles.contains('ACCOUNT_OWNER') == true;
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
  Widget get dropdownIcon => ico(Icons.keyboard_arrow_down_rounded, 20, muted);
  String get brand => profile?.businessName ?? 'WashaSpot';
  String get cancel => l('Cancel', 'Ghairi');
  String get unavailable => l('Unavailable', 'Haipatikani');
  String get empty => l('Nothing here yet', 'Bado hakuna taarifa');
  String get version => l('Version', 'Toleo');
  String get today => l('Today', 'Leo');
  String role(String code) => switch (code) {
    'ACCOUNT_OWNER' => ownerLabel,
    'NETWORK_OPERATOR' => network,
    'SALES_AGENT' => sales,
    _ => code,
  };
  String status(String? code) => switch (code) {
    'ACTIVE' => active,
    'READY' => l('Ready', 'Tayari'),
    'DEGRADED' => l('Check setup', 'Kagua mipangilio'),
    'DISCONNECTED' || 'NOT_CONFIGURED' => l('Not connected', 'Haijaunganishwa'),
    'INVITED' => l('Invited', 'Amealikwa'),
    'SUSPENDED' => l('Suspended', 'Amesimamishwa'),
    'DRAFT' => draft,
    'PUBLISHED' => live,
    'ARCHIVED' => l('Archived', 'Imehifadhiwa'),
    'PENDING_APPROVAL' => l('Pending approval', 'Inasubiri idhini'),
    'REPLACE_KEYS' => l('Replace credentials', 'Badilisha taarifa'),
    'REVOKED' => l('Revoked', 'Imeondolewa'),
    'PAUSED' => l('Paused', 'Imesitishwa'),
    _ => unavailable,
  };
  Widget searchBox(
    TextEditingController controller,
    String hint,
    VoidCallback refresh,
  ) => TextField(
    controller: controller,
    onChanged: (_) => refresh(),
    autocorrect: false,
    enableSuggestions: false,
    textInputAction: TextInputAction.search,
    decoration: decoration(Icons.search_rounded, hint).copyWith(
      suffixIcon: controller.text.isEmpty
          ? null
          : IconButton(
              tooltip: l('Clear search', 'Futa utafutaji'),
              icon: ico(Icons.close_rounded, 20, muted),
              onPressed: () {
                controller.clear();
                refresh();
              },
            ),
    ),
  );
  Widget refreshButton(VoidCallback refresh) => IconButton(
    tooltip: l('Refresh', 'Pakia upya'),
    icon: ico(Icons.refresh_rounded, 23, muted),
    onPressed: refresh,
  );
  String date(DateTime? d, {DateTime? businessDay}) {
    if (d == null) return unavailable;
    final now = DateUtils.dateOnly(businessDay ?? DateTime.now());
    if (DateUtils.isSameDay(d, now)) return today;
    if (DateUtils.isSameDay(d, DateTime(now.year, now.month, now.day - 1))) {
      return l('Yesterday', 'Jana');
    }
    return '${d.day}/${d.month}/${d.year}';
  }

  String time(DateTime? d) => d == null
      ? ''
      : MaterialLocalizations.of(context).formatTimeOfDay(
          TimeOfDay.fromDateTime(d),
          alwaysUse24HourFormat: true,
        );
  Widget link(IconData i, String title, Widget target, {String? sub}) =>
      tap(menu(i, title, sub: sub), () => open(target));
  Future<void> open(Widget page) =>
      Navigator.push<void>(context, MaterialPageRoute(builder: (_) => page));
  Widget failure(Object? e, {VoidCallback? retryAction}) {
    final denied =
        e is OwnerRepositoryException && e.messageKey == 'permissionDenied';
    return col([
      banner(
        denied ? Icons.lock_outline_rounded : Icons.info_outline_rounded,
        denied
            ? l('Access restricted', 'Huna ruhusa')
            : l('Could not load settings', 'Mipangilio haijapakiwa'),
        denied
            ? l('Ask the owner for access.', 'Omba ruhusa kwa mmiliki.')
            : l(
                'Check your connection and try again.',
                'Kagua intaneti yako kisha jaribu tena.',
              ),
        warn: true,
      ),
      if (!denied && retryAction != null)
        secondary(retry, onPressed: retryAction),
    ]);
  }

  Widget warning(Object? e) => note(
    Icons.info_outline_rounded,
    switch (e is OwnerRepositoryException ? e.apiCode : null) {
      'MEMBER_CHANGED' => l(
        'Access changed. Reopen this member to review the latest roles.',
        'Ruhusa zimebadilika. Fungua taarifa za mfanyakazi tena.',
      ),
      'MEMBER_ALREADY_EXISTS' => l(
        'Already on the team.',
        'Tayari yupo kwenye timu.',
      ),
      'OWNER_SELF_LOCKOUT' || 'LAST_ACCOUNT_OWNER' => l(
        'Keep an active account owner.',
        'Acha mmiliki wa akaunti aliye hai.',
      ),
      'TEMPLATE_DRAFT_CONFLICT' || 'BRANDING_DRAFT_CONFLICT' => l(
        'The draft changed. Open it again.',
        'Rasimu imebadilika. Ifungue tena.',
      ),
      'OWNER_PERMISSION_DENIED' || 'PERMISSION_DENIED' => l(
        'Ask the owner for access.',
        'Omba ruhusa kwa mmiliki.',
      ),
      'TEMPLATE_VARIABLE_NOT_ALLOWED' => l(
        'Check the message variables.',
        'Kagua vigezo vya ujumbe.',
      ),
      _ => l(
        'Could not confirm changes. Try again.',
        'Mabadiliko hayajathibitishwa. Jaribu tena.',
      ),
    },
    warn: true,
  );
  Widget load<T>(
    String title,
    Future<T> future,
    VoidCallback refresh,
    Widget Function(T) ready,
  ) => FutureBuilder<T>(
    future: future,
    builder: (_, s) {
      if (s.connectionState != ConnectionState.done) {
        return page(title, [const LinearProgressIndicator()]);
      }
      if (!s.hasData || s.hasError) {
        return page(title, [failure(s.error, retryAction: refresh)]);
      }
      return ready(s.requireData);
    },
  );
  Future<bool> confirm(
    String title,
    String text, {
    IconData? icon,
    String? action,
    List<Widget> body = const [],
  }) async =>
      await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        barrierColor: Colors.black.withAlpha(94),
        backgroundColor: surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        builder: (ctx) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(19, 12, 19, 16),
            child: col([
              Center(
                child: Container(
                  width: 39,
                  height: 4,
                  decoration: BoxDecoration(
                    color: border,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
              gap(22),
              if (icon != null) ...[
                Center(child: disc(icon, d: 64, r: 32)),
                gap(15),
                txt(title, 22, ink, heavy, TextAlign.center),
                gap(10),
                txt(text, 15, muted, reg, TextAlign.center),
              ] else ...[
                lane([
                  Expanded(child: txt(title, 23, ink, heavy)),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    icon: ico(Icons.close_rounded, 23, muted),
                  ),
                ]),
                gap(13),
                txt(text, 15, muted),
                gap(18),
                ...body,
              ],
              gap(24),
              primary(
                action ?? publish,
                ic: Icons.check_rounded,
                onPressed: () => Navigator.pop(ctx, true),
              ),
              secondary(cancel, onPressed: () => Navigator.pop(ctx, false)),
            ]),
          ),
        ),
      ) ??
      false;
  String get settings => l('Settings', 'Mipangilio');
  String get business => l('Business settings', 'Mipangilio ya biashara');
  String get customer => l('Customer payments', 'Malipo ya wateja');
  String get branding => l('Portal branding', 'Mwonekano wa tovuti');
  String get roles => l('Roles and permissions', 'Majukumu na ruhusa');
  String get activity => l('Activity log', 'Historia ya shughuli');
  String get messages => l('Message templates', 'Violezo vya ujumbe');
  String get links => l('Integrations', 'Miunganisho');
  String get look => l('Appearance and language', 'Mwonekano na lugha');
  String get subscription => l('Subscription', 'Usajili');
  String get signout => l('Sign out', 'Ondoka');
  String get save => l('Save changes', 'Hifadhi mabadiliko');
  String get preview => l('Preview', 'Hakiki');
  String get publish => l('Publish', 'Chapisha');
  String get ownerLabel => l('Account owner', 'Mmiliki wa akaunti');
  String get sales => l('Sales agent', 'Wakala wa mauzo');
  String get network => l('Network operator', 'Msimamizi wa mtandao');
  String get live => l('Published', 'Imechapishwa');
  String get draft => l('Draft', 'Rasimu');
  String get active => l('Active', 'Hai');
  String get tpl => l('Voucher issued', 'Vocha imetolewa');
  String get headline => l('Welcome to Wi-Fi', 'Karibu kwenye Wi-Fi');
  Widget menu(IconData icon, String title, {String? sub, bool red = false}) =>
      pad(
        lane([
          disc(
            icon,
            d: 38,
            r: 12,
            tint: red ? v.danger : null,
            fill: red ? v.dangerSurface : null,
          ),
          sp(12),
          Expanded(
            child: col([
              fit(txt(title, 16, red ? v.danger : ink, bold)),
              if (sub != null) ...[gap(3), fit(txt(sub, 13, muted, reg))],
            ]),
          ),
          sp(6),
          ico(Icons.chevron_right_rounded, 20, muted),
        ]),
        0,
        12,
      );
  Widget summary(
    IconData i,
    String a,
    String b, {
    String? state,
    int level = 0,
  }) => box(
    lane([
      disc(i, d: 46),
      sp(13),
      Expanded(
        child: col([
          fit(txt(a, 18, ink, heavy)),
          gap(4),
          fit(txt(b, 14, muted, reg)),
        ]),
      ),
      if (state != null) ...[sp(4), badge(state, type: level)],
    ]),
    x: 15,
    y: 16,
  );
  Widget choice(
    IconData icon,
    String label,
    bool checked, {
    String? sub,
    bool multi = false,
  }) => pad(
    lane([
      disc(
        icon,
        d: 37,
        fill: checked ? mint : c.surfaceContainerLow,
        tint: checked ? accent : muted,
      ),
      sp(12),
      Expanded(
        child: col([
          fit(txt(label, 16, ink, bold)),
          if (sub != null) ...[gap(3), txt(sub, 13, muted, reg)],
        ]),
      ),
      sp(10),
      ico(
        multi
            ? (checked
                  ? Icons.check_box_rounded
                  : Icons.check_box_outline_blank_rounded)
            : (checked
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_unchecked_rounded),
        22,
        checked ? accent : muted,
      ),
    ]),
    0,
    14,
  );
}
