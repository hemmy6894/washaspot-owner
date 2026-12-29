import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/data/owner_repositories.dart';
import '../agent_layout.dart';

class InviteAgentPage extends StatefulWidget {
  const InviteAgentPage({super.key});
  @override
  State<InviteAgentPage> createState() => _InviteAgentPageState();
}

class _InviteAgentPageState extends State<InviteAgentPage> {
  final _name = TextEditingController(), _email = TextEditingController();
  final _selected = <String>{};
  late Future<AgentOptions> _options;
  bool _busy = false, _validate = false;
  Object? _error;
  OwnerAgent? _sent;
  String? _key;
  String? _payload;
  @override
  void initState() {
    super.initState();
    _name.addListener(_edited);
    _email.addListener(_edited);
    _load();
  }

  void _edited() {
    if (_validate || _error != null) setState(() => _error = null);
  }

  void _load() {
    _options = context.read<AgentRepository>().fetchAgentOptions();
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  bool get _validEmail =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(_email.text.trim());
  Future<void> _send() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    final email = _email.text.trim(), name = _name.text.trim();
    setState(() {
      _validate = true;
      _error = null;
    });
    if (name.isEmpty || !_validEmail || _selected.isEmpty) return;
    final ids = _selected.toList()..sort();
    final payload = [name, email, ...ids].join('\n');
    if (payload != _payload) {
      _key = 'agent-${DateTime.now().microsecondsSinceEpoch}';
      _payload = payload;
    }
    setState(() => _busy = true);
    try {
      final result = await context.read<AgentRepository>().createAgent(
        name: name,
        email: email,
        siteIds: ids,
        voucherBatchIds: const [],
        idempotencyKey: _key!,
      );
      if (!mounted) return;
      if (result.invitationStatus != 'PENDING_ACCEPTANCE' ||
          result.status != 'INACTIVE' ||
          result.email?.toLowerCase() != email.toLowerCase() ||
          !result.siteIds.toSet().containsAll(ids) ||
          result.siteIds.length != ids.length) {
        throw const OwnerRepositoryException('invalidApiResponse');
      }
      setState(() => _sent = result);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _again() {
    _name.clear();
    _email.clear();
    setState(() {
      _payload = null;
      _sent = null;
      _selected.clear();
      _validate = false;
      _error = null;
      _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final ui = AgentLayout(context);
    void close() => Navigator.maybePop(context);
    return FutureBuilder(
      future: _options,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return ui.loadingPage(ui.invite);
        }
        if (snapshot.hasError) {
          return ui.problem(ui.invite, snapshot.error, () => setState(_load));
        }
        final options = snapshot.requireData;
        final agent = _sent;
        if (agent != null) {
          return ui.page(
            ui.l('Invitation sent', 'Mwaliko umetumwa'),
            [
              ui.gap(28),
              ui.box(
                ui.col([
                  ui.gap(12),
                  Center(
                    child: ui.disc(
                      Icons.mark_email_read_outlined,
                      d: 72,
                      r: 36,
                    ),
                  ),
                  ui.gap(19),
                  ui.txt(agent.name, 23, ui.ink, heavy, TextAlign.center),
                  ui.gap(5),
                  ui.txt(
                    agent.email ?? '',
                    15,
                    ui.muted,
                    reg,
                    TextAlign.center,
                  ),
                  ui.gap(16),
                  Center(child: ui.fit(ui.badge(ui.pending, type: 1))),
                  ui.gap(12),
                ]),
              ),
              ui.gap(20),
              ui.group([
                ui.detail(
                  agent.siteIds.length == 1
                      ? ui.l('Location', 'Eneo')
                      : ui.sites,
                  ui.locations(options, agent.siteIds),
                ),
                ui.detail(
                  ui.l('Role', 'Jukumu'),
                  ui.l('Sales agent', 'Wakala wa mauzo'),
                ),
              ]),
            ],
            actions: [
              ui.primary(
                ui.l('View agents', 'Ona mawakala'),
                ic: Icons.people_alt_outlined,
                onPressed: close,
              ),
              ui.secondary(
                ui.l('Invite another agent', 'Alika wakala mwingine'),
                onPressed: _again,
              ),
            ],
          );
        }
        return ui.page(
          ui.invite,
          [
            ui.field(
              ui.l('Full name', 'Jina kamili'),
              _name,
              icon: Icons.person_outline_rounded,
              enabled: !_busy,
              limit: 120,
            ),
            ui.col([
              if (_validate && _name.text.trim().isEmpty) ...[
                ui.txt(
                  ui.l('Enter a full name.', 'Weka jina kamili.'),
                  14,
                  ui.v.danger,
                ),
                ui.gap(15),
              ],
            ]),
            ui.field(
              ui.l('Email', 'Barua pepe'),
              _email,
              icon: Icons.mail_outline_rounded,
              enabled: !_busy,
              keyboardType: TextInputType.emailAddress,
              limit: 255,
            ),
            if (_validate && !_validEmail) ...[
              ui.txt(
                ui.l('Enter a valid email address.', 'Weka barua pepe sahihi.'),
                14,
                ui.v.danger,
              ),
              ui.gap(15),
            ],
            ui.gap(7),
            ...ui.locationChoices(options, _selected, (id) {
              if (!_busy) {
                setState(() {
                  if (!_selected.remove(id)) _selected.add(id);
                });
              }
            }),
            ui.gap(18),
            if (_validate && _selected.isEmpty) ...[
              ui.txt(
                ui.l('Choose a location.', 'Chagua eneo.'),
                14,
                ui.v.danger,
              ),
              ui.gap(12),
            ],
            ui.note(
              Icons.shield_outlined,
              ui.l(
                'Access starts after the invitation is accepted.',
                'Ruhusa huanza baada ya mwaliko kukubaliwa.',
              ),
            ),
            if (_error != null) ...[
              ui.gap(14),
              ui.txt(ui.failure(_error), 14, ui.v.danger),
            ],
          ],
          actions: [
            if (options.sites.isNotEmpty)
              ui.primary(
                ui.l('Send invitation', 'Tuma mwaliko'),
                ic: Icons.send_rounded,
                loading: _busy,
                onPressed: _send,
              ),
            ui.secondary(ui.cancel, onPressed: _busy ? null : close),
          ],
        );
      },
    );
  }
}
