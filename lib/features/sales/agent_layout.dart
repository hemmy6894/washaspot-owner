import 'package:material_ui/material_ui.dart';

import '../../core/data/owner_repositories.dart';
import '../plans/plan_duration.dart';
import '../../shared/widgets/workspace_layout.dart';
import 'sales_display.dart';
export 'sales_display.dart' show bold, heavy, reg, white, denied;

Future<(T, AgentOptions)> withAgentOptions<T extends Object>(
  Future<T> request,
  AgentRepository repo,
) async {
  final data = await Future.wait<Object>([request, repo.fetchAgentOptions()]);
  return (data.first as T, data.last as AgentOptions);
}

class AgentLayout extends WorkspaceLayout {
  String get all => l('All locations', 'Maeneo yote');
  String get back => l('Back to sales', 'Rudi kwenye mauzo');
  @override
  Widget detail(String a, String b, {bool strong = false}) => pad(
    lane([
      Expanded(child: txt(a, 14, muted)),
      sp(8),
      Flexible(child: txt(b, strong ? 17 : 15, ink, bold)),
    ]),
    0,
    15,
  );
  AgentLayout(super.context);
  String get agents => l('Agents and resellers', 'Mawakala na wauzaji');
  String get invite => l('Invite an agent', 'Alika wakala');
  String get active => l('Active', 'Hai');
  String get suspended => l('Suspended', 'Amesimamishwa');
  String get waiting => l('Invited', 'Amealikwa');
  String get batches => l('Voucher batches', 'Makundi ya vocha');
  String get sites => l('Locations', 'Maeneo');
  String get assigned => l('Assigned access', 'Ruhusa alizopewa');
  String get backAgents => l('Back to agents', 'Rudi kwa mawakala');
  String get suspend => l('Suspend access', 'Simamisha ruhusa');
  String get restore => l('Restore access', 'Rudisha ruhusa');
  String get edit => l('Edit assignments', 'Hariri ruhusa');
  String get pending => l('Waiting for acceptance', 'Inasubiri kukubaliwa');
  String get cancel => l('Cancel', 'Ghairi');
  String get unassigned => l('None assigned', 'Hakuna');
  String get unavailable => l('Unavailable', 'Haipatikani');
  String selected(int n) =>
      l('$n selected', n == 1 ? '1 limechaguliwa' : '$n yamechaguliwa');
  String locations(AgentOptions options, Iterable<String> ids) => ids.isEmpty
      ? unassigned
      : ids.map((id) => options.sites[id] ?? unavailable).join(' · ');
  String batchName(AgentOptions options, String id) {
    final batch = options.batches[id];
    if (batch == null) return unavailable;
    final name = batch.name ?? l('Voucher batch', 'Kundi la vocha');
    if (batch.name != null && options.uniqueLabel(batch)) {
      return name;
    }
    return '$name · ${id.substring(id.length > 6 ? id.length - 6 : 0).toUpperCase()}';
  }

  String batchSubtitle(AgentOptions options, AgentBatch b) {
    final seconds = b.seconds;
    return [
      options.sites[b.siteId] ?? unavailable,
      if (seconds != null && seconds > 0)
        PlanDuration.fromSeconds(seconds, name: b.name).label(strings),
      if (b.status != 'READY') unavailable,
    ].join(' · ');
  }

  String status(OwnerAgent a, {bool full = false}) =>
      a.invitationStatus == 'EXPIRED'
      ? l('Invitation expired', 'Mwaliko umeisha')
      : a.invited
      ? (full ? pending : waiting)
      : a.active
      ? active
      : suspended;
  int tone(OwnerAgent a) => a.invitationStatus == 'EXPIRED'
      ? 2
      : a.invited
      ? 1
      : a.active
      ? 0
      : 2;

  Widget avatar(OwnerAgent agent, [double size = 44]) {
    final parts = agent.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty);
    final initials = parts
        .take(2)
        .map((s) => s.characters.first)
        .join()
        .toUpperCase();
    final level = agent.invited ? 1 : tone(agent);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: [mint, v.warningSurface, v.dangerSurface][level],
      ),
      child: Center(
        child: fit(
          txt(
            initials,
            size * .36,
            [accent, v.warning, v.danger][level],
            heavy,
          ),
        ),
      ),
    );
  }

  Widget choice(
    String name,
    bool selected,
    VoidCallback onTap, {
    String? sub,
  }) => Semantics(
    checked: selected,
    child: tap(
      pad(
        lane([
          ico(
            selected
                ? Icons.check_box_rounded
                : Icons.check_box_outline_blank_rounded,
            23,
            selected ? accent : muted,
          ),
          sp(11),
          Expanded(
            child: col([
              txt(name, 15, ink, bold),
              if (sub != null) ...[gap(3), txt(sub, 13, muted)],
            ]),
          ),
        ]),
        1,
        14,
      ),
      onTap,
    ),
  );
  List<Widget> locationChoices(
    AgentOptions options,
    Set<String> ids,
    ValueChanged<String> toggle,
  ) => [
    h(sites, selected(ids.length)),
    gap(10),
    if (options.sites.isEmpty)
      note(
        Icons.place_outlined,
        l('No locations available.', 'Hakuna maeneo yanayopatikana.'),
      )
    else
      group([
        for (final entry in options.sites.entries)
          choice(entry.value, ids.contains(entry.key), () => toggle(entry.key)),
      ]),
  ];
  Widget sheet(String title, List<Widget> children) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
      child: col([
        lane([
          Expanded(child: txt(title, 21, ink, heavy)),
          CloseButton(onPressed: () => Navigator.pop(context)),
        ]),
        gap(12),
        ...children,
        gap(16),
        secondary(cancel, onPressed: () => Navigator.pop(context)),
      ]),
    ),
  );

  String failure(Object? error) {
    if (denied(error)) {
      return l('Ask the owner for access.', 'Omba ruhusa kwa mmiliki.');
    }
    if (error is OwnerRepositoryException &&
        error.apiCode == 'MEMBER_ALREADY_EXISTS') {
      return l(
        'This person is already on the team.',
        'Mtu huyu tayari yupo kwenye timu.',
      );
    }
    return l(
      'Could not confirm changes. Try again.',
      'Mabadiliko hayajathibitishwa. Jaribu tena.',
    );
  }

  Widget problem(
    String title,
    Object? error,
    VoidCallback refresh, {
    bool list = false,
  }) {
    final restricted = denied(error);
    return page(
      title,
      [
        gap(86),
        Center(
          child: disc(
            restricted ? Icons.lock_outline_rounded : Icons.wifi_off_rounded,
            d: 74,
            r: 37,
          ),
        ),
        gap(20),
        txt(
          restricted
              ? l('Access restricted', 'Huna ruhusa')
              : l('Could not load agents', 'Mawakala hawajapakiwa'),
          22,
          ink,
          heavy,
          TextAlign.center,
        ),
        gap(10),
        txt(
          restricted
              ? failure(error)
              : l(
                  'Check your connection and try again.',
                  'Kagua intaneti yako kisha jaribu tena.',
                ),
          15,
          muted,
          reg,
          TextAlign.center,
        ),
      ],
      actions: [
        if (!restricted)
          primary(retry, ic: Icons.refresh_rounded, onPressed: refresh),
        secondary(
          list ? back : backAgents,
          onPressed: () => Navigator.maybePop(context),
        ),
      ],
    );
  }

  Widget loadingPage(String title) =>
      page(title, [gap(86), const Center(child: CircularProgressIndicator())]);
}
