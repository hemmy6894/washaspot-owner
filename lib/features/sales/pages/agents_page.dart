import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/data/owner_repositories.dart';
import '../agent_layout.dart';
import 'agent_detail_page.dart';
import 'invite_agent_page.dart';

class AgentsPage extends StatefulWidget {
  const AgentsPage({super.key});
  @override
  State<AgentsPage> createState() => _AgentsPageState();
}

class _AgentsPageState extends State<AgentsPage> {
  late Future<(List<OwnerAgent>, AgentOptions)> _future;
  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final repo = context.read<AgentRepository>();
    _future = withAgentOptions(repo.fetchAgents(), repo);
  }

  void _reload() => setState(_load);
  Future<void> _open(Widget page) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => page),
    );
    if (mounted) _reload();
  }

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
        final sections = [
          (
            ui.l('Active agents', 'Mawakala hai'),
            agents.where((a) => a.active),
          ),
          (ui.l('Invitations', 'Mialiko'), agents.where((a) => a.invited)),
          (
            ui.l('Suspended', 'Waliosimamishwa'),
            agents.where((a) => !a.active && !a.invited),
          ),
        ];
        return ui.page(
          ui.agents,
          [
            ui.lane([
              ui.ico(Icons.place_outlined),
              ui.sp(6),
              Expanded(child: ui.txt(ui.all, 15, ui.muted)),
              ui.tap(
                SizedBox(
                  width: 42,
                  height: 40,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: ui.ico(Icons.refresh_rounded),
                  ),
                ),
                _reload,
                label: ui.l('Refresh', 'Onyesha upya'),
              ),
            ]),
            ui.gap(11),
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
            ] else
              for (final (label, rows) in sections)
                if (rows.isNotEmpty) ...[
                  ui.h(label, rows.length.toString()),
                  ui.gap(11),
                  ui.group([
                    for (final a in rows)
                      ui.tap(
                        ui.pad(
                          ui.lane([
                            ui.avatar(a),
                            ui.sp(12),
                            Expanded(
                              child: ui.col([
                                ui.txt(a.name, 16, ui.ink, bold),
                                ui.gap(4),
                                ui.txt(
                                  ui.locations(options, a.siteIds),
                                  13,
                                  ui.muted,
                                  reg,
                                ),
                              ]),
                            ),
                            ui.sp(6),
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth:
                                    MediaQuery.sizeOf(context).width * .32,
                              ),
                              child: ui.fit(
                                ui.badge(ui.status(a), type: ui.tone(a)),
                              ),
                            ),
                            ui.sp(4),
                            ui.ico(Icons.chevron_right_rounded, 18, ui.muted),
                          ]),
                          0,
                          15,
                        ),
                        () => _open(AgentDetailPage(agentId: a.agentId)),
                      ),
                  ]),
                  ui.gap(21),
                ],
          ],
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
