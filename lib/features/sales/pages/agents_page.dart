import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/data/owner_repositories.dart';
import '../agent_layout.dart';
import 'agent_commissions_page.dart';
import 'agent_detail_page.dart';
import 'invite_agent_page.dart';

class AgentsPage extends StatefulWidget {
  const AgentsPage({super.key});
  @override
  State<AgentsPage> createState() => _AgentsPageState();
}

enum _Status { all, active, invited, suspended }

class _AgentsPageState extends State<AgentsPage> {
  late Future<(List<OwnerAgent>, AgentOptions)> _future;
  final _search = TextEditingController();
  _Status _status = _Status.all;
  String? _location;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _load() {
    final repo = context.read<AgentRepository>();
    _future = withAgentOptions(repo.fetchAgents(), repo);
  }

  void _reload() => setState(_load);
  Future<void> _open(Widget page) async {
    FocusScope.of(context).unfocus();
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => page),
    );
    if (mounted) _reload();
  }

  void _clear() => setState(() {
    _search.clear();
    _status = _Status.all;
    _location = null;
  });

  Iterable<OwnerAgent> _matches(List<OwnerAgent> people, String? location) {
    final query = _search.text.trim().toLowerCase();
    return people.where((a) {
      if (location != null && !a.siteIds.contains(location)) return false;
      if (!a.name.toLowerCase().contains(query) &&
          !(a.email ?? '').toLowerCase().contains(query)) {
        return false;
      }
      return switch (_status) {
        _Status.all => true,
        _Status.active => a.active,
        _Status.invited => a.invited,
        _Status.suspended => !a.active && !a.invited,
      };
    });
  }

  Future<void> _chooseLocation(
    List<OwnerAgent> agents,
    AgentOptions options,
  ) async {
    FocusScope.of(context).unfocus();
    var selected = _location;
    final apply = await showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => StatefulBuilder(
        builder: (context, update) {
          final ui = AgentLayout(context);
          final count = _matches(agents, selected).length;
          final locations = <String?, String>{null: ui.all, ...options.sites};
          return ui.sheet(ui.l('Filter by location', 'Chuja kwa eneo'), [
            ui.group([
              for (final entry in locations.entries)
                Semantics(
                  checked: selected == entry.key,
                  child: ui.tap(
                    ui.pad(
                      ui.lane([
                        ui.disc(Icons.place_outlined, d: 34),
                        ui.sp(12),
                        Expanded(child: ui.txt(entry.value, 16, ui.ink, bold)),
                        ui.ico(
                          selected == entry.key
                              ? Icons.radio_button_checked_rounded
                              : Icons.radio_button_unchecked_rounded,
                          22,
                          selected == entry.key ? ui.accent : ui.muted,
                        ),
                      ]),
                      0,
                      12,
                    ),
                    () => update(() => selected = entry.key),
                  ),
                ),
            ]),
            ui.gap(18),
            ui.primary(
              ui.l(
                count == 1 ? 'Show 1 person' : 'Show $count people',
                count == 1 ? 'Onyesha mtu 1' : 'Onyesha watu $count',
              ),
              onPressed: () => Navigator.pop(context, true),
            ),
          ]);
        },
      ),
    );
    if (mounted && apply == true) setState(() => _location = selected);
  }

  Widget _filters(AgentLayout ui) {
    final labels = {
      _Status.all: ui.l('All', 'Wote'),
      _Status.active: ui.active,
      _Status.invited: ui.l('Invited', 'Mialiko'),
      _Status.suspended: ui.l('Suspended', 'Waliosimamishwa'),
    };
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final item in labels.entries)
          Semantics(
            selected: _status == item.key,
            child: ui.tap(
              ui.box(
                ui.txt(
                  item.value,
                  14,
                  _status == item.key ? ui.c.onPrimary : ui.muted,
                  bold,
                ),
                x: 11,
                y: 11,
                r: 14,
                shadow: false,
                fill: _status == item.key ? ui.c.primary : ui.surface,
                stroke: _status == item.key ? ui.c.primary : ui.border,
              ),
              () => setState(() => _status = item.key),
            ),
          ),
      ],
    );
  }

  Widget _row(AgentLayout ui, OwnerAgent a, AgentOptions options) => ui.tap(
    ui.pad(
      ui.lane([
        ui.avatar(a, 40),
        ui.sp(10),
        Expanded(
          child: ui.col([
            ui.txt(a.name, 16, ui.ink, bold),
            ui.gap(4),
            ui.txt(ui.locations(options, a.siteIds), 13, ui.muted, reg),
          ]),
        ),
        ui.sp(6),
        ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * .30,
          ),
          child: ui.fit(
            ui.badge(
              a.invitationStatus == 'EXPIRED'
                  ? ui.l('Expired', 'Umeisha')
                  : ui.status(a),
              type: ui.tone(a),
            ),
          ),
        ),
        ui.sp(3),
        ui.ico(Icons.chevron_right_rounded, 18, ui.muted),
      ]),
      0,
      14,
    ),
    () => _open(AgentDetailPage(agentId: a.agentId)),
  );

  @override
  Widget build(BuildContext context) {
    final ui = AgentLayout(context);
    return FutureBuilder(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return ui.loadingPage(ui.agents);
        }
        if (snapshot.hasError) {
          return ui.problem(ui.agents, snapshot.error, _reload, list: true);
        }
        final (agents, options) = snapshot.requireData;
        final matches = _matches(agents, _location).toList();
        final count = matches.length;
        return ui.page(
          ui.agents,
          [
            if (canViewCommissions(context)) ...[
              ui.group([
                ui.item(
                  Icons.account_balance_wallet_outlined,
                  ui.l('Agent commissions', 'Kamisheni za mawakala'),
                  ui.l('Rates and balances', 'Viwango na salio'),
                  onTap: () => _open(const AgentCommissionsPage()),
                ),
              ]),
              ui.gap(14),
            ],
            if (agents.isEmpty) ...[
              ui.gap(70),
              Center(child: ui.disc(Icons.group_add_outlined, d: 76, r: 38)),
              ui.gap(20),
              ui.txt(
                ui.l('No agents yet', 'Bado hakuna mawakala'),
                22,
                ui.ink,
                heavy,
                TextAlign.center,
              ),
              ui.gap(10),
              ui.txt(
                ui.l(
                  'Invite someone to help with sales.',
                  'Alika mtu akusaidie kuuza.',
                ),
                15,
                ui.muted,
                reg,
                TextAlign.center,
              ),
            ] else ...[
              TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                textInputAction: TextInputAction.search,
                autocorrect: false,
                decoration: ui
                    .decoration(
                      Icons.search_rounded,
                      ui.l(
                        'Search by name or email',
                        'Tafuta jina au barua pepe',
                      ),
                    )
                    .copyWith(
                      suffixIcon: _search.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: ui.l('Clear search', 'Futa utafutaji'),
                              onPressed: () => setState(_search.clear),
                              icon: const Icon(Icons.close_rounded),
                            ),
                    ),
              ),
              ui.gap(13),
              _filters(ui),
              ui.gap(7),
              ui.lane([
                Expanded(
                  child: ui.tap(
                    ui.pad(
                      ui.lane([
                        ui.ico(Icons.place_outlined, 19),
                        ui.sp(4),
                        Flexible(
                          child: ui.txt(
                            _location == null
                                ? ui.all
                                : options.sites[_location] ?? ui.unavailable,
                            15,
                            ui.accent,
                            bold,
                          ),
                        ),
                        ui.ico(Icons.expand_more_rounded),
                      ]),
                      0,
                      14,
                    ),
                    () => _chooseLocation(agents, options),
                  ),
                ),
                ui.txt(
                  ui.l(
                    count == 1 ? '1 person' : '$count people',
                    count == 1 ? 'Mtu 1' : 'Watu $count',
                  ),
                  14,
                  ui.muted,
                ),
              ]),
              ui.gap(5),
              if (matches.isEmpty) ...[
                ui.gap(39),
                Center(
                  child: ui.disc(Icons.person_search_outlined, d: 67, r: 30),
                ),
                ui.gap(16),
                ui.txt(
                  ui.l('No matching agents', 'Hakuna wakala aliyepatikana'),
                  20,
                  ui.ink,
                  heavy,
                  TextAlign.center,
                ),
              ] else
                ui.group([for (final a in matches) _row(ui, a, options)]),
              if (_location != null ||
                  _status != _Status.all ||
                  _search.text.isNotEmpty)
                ui.secondary(
                  ui.l('Clear filters', 'Ondoa vichujio'),
                  onPressed: _clear,
                ),
            ],
          ],
          trailing: IconButton(
            tooltip: ui.l('Refresh', 'Onyesha upya'),
            onPressed: _reload,
            icon: ui.ico(Icons.refresh_rounded, 23, ui.muted),
          ),
          actions: [
            ui.primary(
              ui.invite,
              ic: Icons.person_add_alt_1_rounded,
              onPressed: () => _open(const InviteAgentPage()),
            ),
            ui.secondary(ui.back, onPressed: () => Navigator.maybePop(context)),
          ],
        );
      },
    );
  }
}
