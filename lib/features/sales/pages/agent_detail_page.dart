import 'dart:math';

import 'package:flutter/foundation.dart' show setEquals;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/data/owner_repositories.dart';
import '../agent_layout.dart';
import 'agent_commissions_page.dart';

class AgentDetailPage extends StatefulWidget {
  const AgentDetailPage({super.key, required this.agentId});
  final String agentId;
  @override
  State<AgentDetailPage> createState() => _AgentDetailPageState();
}

class _AgentDetailPageState extends State<AgentDetailPage> {
  late Future<(OwnerAgent, AgentOptions)> _future;
  bool _saved = false;
  bool _sending = false;
  String? _replacement, _previousId, _key;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _error = null;
    final repo = context.read<AgentRepository>();
    _future = withAgentOptions(repo.fetchAgent(widget.agentId), repo);
  }

  Future<void> _resend(OwnerAgent agent, AgentOptions options) async {
    if (_sending ||
        !agent.canManage ||
        !agent.invited ||
        agent.invitationId == null ||
        agent.email == null) {
      return;
    }
    final confirm = await showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        final ui = AgentLayout(context);
        return ui.sheet(ui.l('Send a new invitation?', 'Utume mwaliko mpya?'), [
          ui.txt(agent.email!, 16, ui.ink, bold),
          ui.gap(16),
          ui.group([
            ui.detail(ui.sites, ui.locations(options, agent.siteIds)),
            ui.detail(ui.batches, agent.voucherBatchIds.length.toString()),
          ]),
          ui.gap(16),
          ui.note(
            Icons.link_off_rounded,
            ui.l(
              'The old link will stop working.',
              'Kiungo cha awali hakitafanya kazi tena.',
            ),
          ),
          ui.gap(20),
          ui.primary(
            ui.l('Send invitation', 'Tuma mwaliko'),
            ic: Icons.send_rounded,
            onPressed: () => Navigator.pop(context, true),
          ),
        ]);
      },
    );
    if (!mounted || confirm != true || _sending) return;
    if (_previousId != agent.invitationId) {
      _previousId = agent.invitationId;
      final random = Random.secure();
      _key =
          'resend-${List.generate(16, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join()}';
    }
    setState(() => _sending = true);
    try {
      final result = await context
          .read<AgentRepository>()
          .resendAgentInvitation(
            agentId: agent.agentId,
            invitationId: agent.invitationId!,
            idempotencyKey: _key!,
          );
      if (!mounted) return;
      if (result.agentId != agent.agentId ||
          result.email != agent.email ||
          result.invitationStatus != 'PENDING_ACCEPTANCE' ||
          result.status != 'INACTIVE' ||
          result.invitationId == null ||
          result.invitationId == agent.invitationId ||
          result.invitationExpiresAt == null ||
          !result.invitationExpiresAt!.isAfter(DateTime.now())) {
        throw const OwnerRepositoryException('invalidApiResponse');
      }
      setState(() {
        _replacement = result.invitationId;
        _future = Future.value((result, options));
      });
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Widget _invitation(AgentLayout ui, OwnerAgent agent) {
    final first = agent.name.trim().split(' ').first;
    if (_error != null) {
      return ui.banner(
        Icons.error_outline_rounded,
        ui.l('Invitation not confirmed', 'Mwaliko haujathibitishwa'),
        denied(_error)
            ? ui.failure(_error)
            : ui.l(
                'Refresh before trying again.',
                'Pakia upya kabla ya kujaribu tena.',
              ),
        warn: true,
      );
    }
    if (agent.invitationStatus == 'EXPIRED') {
      return ui.banner(
        Icons.schedule_rounded,
        ui.status(agent),
        ui.l('$first has no access.', '$first hana ruhusa.'),
        warn: true,
      );
    }
    final created = _replacement != null && agent.invitationId == _replacement;
    final expiry = agent.invitationExpiresAt?.toLocal();
    final date = expiry == null
        ? null
        : '${expiry.day}/${expiry.month}/${expiry.year}';
    return ui.banner(
      Icons.mail_outline_rounded,
      created
          ? ui.l('New invitation created', 'Mwaliko mpya umeundwa')
          : ui.pending,
      date == null
          ? ui.l('No active access.', 'Bado hana ruhusa.')
          : ui.l('Link expires on $date.', 'Kiungo kitaisha tarehe $date.'),
      warn: !created,
    );
  }

  Future<void> _open(
    OwnerAgent agent,
    AgentOptions options, {
    bool edit = false,
  }) async {
    final repo = context.read<AgentRepository>();
    final result = await showModalBottomSheet<OwnerAgent>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withAlpha(94),
      builder: (_) => _AccessSheet(
        agent: agent,
        options: options,
        editing: edit,
        repo: repo,
      ),
    );
    if (!mounted || result == null) return;
    setState(() {
      _future = Future.value((result, options));
      _saved = edit;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ui = AgentLayout(context);
    final title = ui.l('Agent details', 'Taarifa za wakala');
    return FutureBuilder(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return ui.loadingPage(title);
        }
        if (snapshot.hasError) {
          return ui.problem(title, snapshot.error, () => setState(_load));
        }
        final (a, options) = snapshot.requireData;
        final first = a.name.trim().split(' ').first;
        final off = !a.active && !a.invited;
        final batches = a.voucherBatchIds
            .map((id) {
              final b = options.batches[id];
              return b == null
                  ? ui.unavailable
                  : '${ui.batchName(options, id)} · ${options.sites[b.siteId] ?? ui.unavailable}';
            })
            .join('\n');
        return ui.page(
          title,
          [
            if (_saved) ...[
              ui.banner(
                Icons.check_rounded,
                ui.l('Changes saved', 'Mabadiliko yamehifadhiwa'),
                ui.l(
                  'Access updated for $first.',
                  'Ruhusa za $first zimesasishwa.',
                ),
              ),
              ui.gap(14),
            ],
            ui.box(
              ui.lane([
                ui.avatar(a, 50),
                ui.sp(14),
                Expanded(
                  child: ui.col([
                    ui.txt(a.name, 19, ui.ink, heavy),
                    if (a.email != null) ...[
                      ui.gap(4),
                      ui.txt(a.email!, 14, ui.muted, reg),
                    ],
                  ]),
                ),
              ]),
              x: 16,
              y: 17,
            ),
            ui.gap(16),
            if (a.invited)
              _invitation(ui, a)
            else
              ui.box(
                ui.lane([
                  ui.ico(
                    off
                        ? Icons.lock_outline_rounded
                        : Icons.check_circle_rounded,
                    20,
                    off ? ui.v.warning : ui.accent,
                  ),
                  ui.sp(9),
                  Expanded(
                    child: ui.txt(
                      ui.status(a),
                      16,
                      off ? ui.v.warning : ui.accent,
                      bold,
                    ),
                  ),
                ]),
                fill: off ? ui.v.warningSurface : ui.mint,
                shadow: false,
                x: 15,
                y: 13,
              ),
            if (!a.invited && canViewCommissions(context)) ...[
              ui.gap(14),
              ui.group([
                ui.item(
                  Icons.account_balance_wallet_outlined,
                  ui.l('Commissions', 'Kamisheni'),
                  a.name,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => AgentCommissionsPage(agentId: a.agentId),
                    ),
                  ),
                ),
              ]),
            ],
            ui.gap(22),
            ui.h(
              a.invited
                  ? ui.l('Access after acceptance', 'Ruhusa baada ya kukubali')
                  : ui.assigned,
            ),
            ui.gap(11),
            ui.group([
              _entry(
                ui,
                Icons.place_outlined,
                ui.sites,
                ui.locations(options, a.siteIds),
              ),
              _entry(
                ui,
                Icons.confirmation_number_outlined,
                ui.batches,
                batches.isEmpty ? ui.unassigned : batches,
              ),
            ]),
            if (!a.active && a.invitationStatus != 'EXPIRED') ...[
              ui.gap(16),
              ui.note(
                Icons.lock_outline_rounded,
                off
                    ? ui.l(
                        '$first cannot access sales.',
                        '$first hawezi kuona mauzo.',
                      )
                    : ui.l(
                        'Access starts when $first accepts.',
                        'Ruhusa itaanza $first akikubali.',
                      ),
                warn: off,
              ),
            ],
          ],
          trailing: a.invited
              ? IconButton(
                  tooltip: ui.l('Refresh', 'Pakia upya'),
                  onPressed: _sending ? null : () => setState(_load),
                  icon: ui.ico(Icons.refresh_rounded, 23, ui.muted),
                )
              : null,
          actions: a.invited || !a.canManage
              ? [
                  if (_error != null)
                    ui.primary(
                      ui.l('Refresh', 'Pakia upya'),
                      ic: Icons.refresh_rounded,
                      onPressed: () => setState(_load),
                    )
                  else if (a.canManage &&
                      a.invited &&
                      a.invitationId != null &&
                      a.invitationId != _replacement &&
                      (a.email?.isNotEmpty ?? false))
                    ui.primary(
                      a.invitationStatus == 'EXPIRED'
                          ? ui.l('Send new invitation', 'Tuma mwaliko mpya')
                          : ui.l('Resend invitation', 'Tuma mwaliko tena'),
                      ic: Icons.outgoing_mail,
                      loading: _sending,
                      onPressed: () => _resend(a, options),
                    ),
                  ui.secondary(
                    ui.backAgents,
                    onPressed: () => Navigator.maybePop(context),
                  ),
                ]
              : [
                  ui.primary(
                    ui.edit,
                    ic: Icons.tune_rounded,
                    onPressed: () => _open(a, options, edit: true),
                  ),
                  if (off)
                    ui.secondary(ui.restore, onPressed: () => _open(a, options))
                  else
                    TextButton(
                      onPressed: () => _open(a, options),
                      child: ui.txt(
                        ui.suspend,
                        15,
                        ui.v.danger,
                        bold,
                        TextAlign.center,
                      ),
                    ),
                ],
        );
      },
    );
  }

  Widget _entry(AgentLayout ui, IconData icon, String label, String value) =>
      ui.pad(
        ui.lane([
          ui.disc(icon),
          ui.sp(12),
          Expanded(
            child: ui.col([
              ui.txt(label, 16, ui.ink, bold),
              ui.gap(4),
              ui.txt(value, 13, ui.muted, reg),
            ]),
          ),
        ]),
        0,
        15,
      );
}

class _AccessSheet extends StatefulWidget {
  const _AccessSheet({
    required this.agent,
    required this.options,
    required this.editing,
    required this.repo,
  });
  final OwnerAgent agent;
  final AgentOptions options;
  final bool editing;
  final AgentRepository repo;
  @override
  State<_AccessSheet> createState() => _AccessSheetState();
}

class _AccessSheetState extends State<_AccessSheet> {
  late final _sites = widget.agent.siteIds.toSet();
  late final _batches = widget.agent.voucherBatchIds.toSet();
  bool _busy = false;
  Object? _error;
  void _toggle(Set<String> selection, String id) {
    if (!_busy) {
      setState(() {
        if (!selection.remove(id)) selection.add(id);
        _error = null;
      });
    }
  }

  Future<void> _save() async {
    if (_busy) return;
    final a = widget.agent;
    final status = widget.editing
        ? null
        : a.active
        ? 'INACTIVE'
        : 'ACTIVE';
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final updated = await widget.repo.updateAgent(
        agentId: a.agentId,
        status: status,
        siteIds: widget.editing ? _sites.toList() : null,
        voucherBatchIds: widget.editing ? _batches.toList() : null,
      );
      if (!mounted) return;
      if (updated.agentId != a.agentId ||
          updated.invited ||
          updated.status != (status ?? a.status) ||
          (widget.editing &&
              (!setEquals(updated.siteIds.toSet(), _sites) ||
                  !setEquals(updated.voucherBatchIds.toSet(), _batches)))) {
        throw const OwnerRepositoryException('invalidApiResponse');
      }
      Navigator.pop(context, updated);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ui = AgentLayout(context);
    final a = widget.agent, options = widget.options;
    final first = a.name.trim().split(' ').first;
    final where = ui.locations(options, a.siteIds);
    final on = !a.active;
    final batches = options.batches.entries.where(
      (e) => e.value.status == 'READY' || a.voucherBatchIds.contains(e.key),
    );
    final action = widget.editing
        ? ui.l('Save changes', 'Hifadhi mabadiliko')
        : on
        ? ui.restore
        : ui.suspend;
    final close = _busy ? null : () => Navigator.pop(context);
    return PopScope(
      canPop: !_busy,
      child: Material(
        color: ui.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(19, 12, 19, 16),
            child: ui.col([
              Center(
                child: Container(
                  width: 39,
                  height: 4,
                  decoration: BoxDecoration(
                    color: ui.border,
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ),
              ui.gap(23),
              if (widget.editing) ...[
                ui.lane([
                  Expanded(child: ui.fit(ui.txt(ui.edit, 23, ui.ink, heavy))),
                  ui.tap(
                    ui.ico(Icons.close_rounded, 23, ui.muted),
                    close,
                    label: ui.cancel,
                  ),
                ]),
                ui.gap(6),
                ui.txt(a.name, 15, ui.muted),
                ui.gap(24),
                ...ui.locationChoices(
                  options,
                  _sites,
                  (id) => _toggle(_sites, id),
                ),
                ui.gap(20),
                ui.h(ui.batches, ui.selected(_batches.length)),
                ui.gap(10),
                if (batches.isEmpty)
                  ui.txt(
                    ui.l(
                      'No voucher batches available.',
                      'Hakuna makundi ya vocha.',
                    ),
                    14,
                    ui.muted,
                  )
                else
                  ui.group([
                    for (final entry in batches)
                      ui.choice(
                        ui.batchName(options, entry.key),
                        _batches.contains(entry.key),
                        () => _toggle(_batches, entry.key),
                        sub: ui.batchSubtitle(options, entry.value),
                      ),
                  ]),
                ui.gap(25),
              ] else ...[
                Center(
                  child: ui.disc(
                    on ? Icons.lock_open_outlined : Icons.lock_outline_rounded,
                    d: 60,
                    r: 30,
                    tint: on ? ui.accent : ui.v.danger,
                    fill: on ? ui.mint : ui.v.dangerSurface,
                  ),
                ),
                ui.gap(16),
                ui.txt(
                  on
                      ? ui.l(
                          'Restore access for $first?',
                          'Rudisha ruhusa za $first?',
                        )
                      : ui.l(
                          'Suspend $first’s access?',
                          'Simamisha ruhusa za $first?',
                        ),
                  22,
                  ui.ink,
                  heavy,
                  TextAlign.center,
                ),
                ui.gap(9),
                ui.txt(
                  on
                      ? ui.l(
                          '$first can manage assigned sales again.',
                          '$first ataweza kushughulikia mauzo tena.',
                        )
                      : a.siteIds.isEmpty
                      ? ui.l(
                          '$first will lose access to sales.',
                          '$first hataweza kuona mauzo.',
                        )
                      : ui.l(
                          '$first will lose access to sales at $where.',
                          '$first hataweza kuona mauzo ya $where.',
                        ),
                  15,
                  ui.muted,
                  reg,
                  TextAlign.center,
                ),
                ui.gap(23),
              ],
              if (_error != null) ...[
                ui.txt(ui.failure(_error), 14, ui.v.danger),
                ui.gap(12),
              ],
              if (widget.editing || on || _busy)
                ui.primary(
                  action,
                  ic: widget.editing
                      ? Icons.check_rounded
                      : Icons.lock_open_outlined,
                  onPressed: _save,
                  loading: _busy,
                )
              else
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: ui.dark
                        ? const Color(0xff992f29)
                        : ui.v.danger,
                    minimumSize: const Size(0, 53),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  onPressed: _save,
                  child: ui.txt(action, 16, white, bold),
                ),
              ui.secondary(ui.cancel, onPressed: close),
            ]),
          ),
        ),
      ),
    );
  }
}
