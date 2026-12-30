import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_controller.dart';
import '../../../core/data/owner_repositories.dart';
import '../sales_display.dart';

bool canViewCommissions(BuildContext context) =>
    context.read<CommissionRepository?>() != null &&
    context.watch<AppController>().owner?.roles.contains('ACCOUNT_OWNER') ==
        true;

String _percent(int bps) => NumberFormat('0.##', 'en').format(bps / 100);

class AgentCommissionsPage extends StatefulWidget {
  const AgentCommissionsPage({super.key, this.agentId});
  final String? agentId;
  @override
  State<AgentCommissionsPage> createState() => _AgentCommissionsState();
}

class _AgentCommissionsState extends State<AgentCommissionsPage> {
  late Future<CommissionLedger> future;
  @override
  void initState() {
    super.initState();
    future = context.read<CommissionRepository>().fetch();
  }

  void reload() {
    final next = context.read<CommissionRepository>().fetch();
    setState(() {
      future = next;
    });
  }

  Future<void> open(CommissionAccount agent, {bool settlement = false}) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _CommissionSheet(agent: agent, settlement: settlement),
    );
    if (mounted && saved == true) reload();
  }

  @override
  Widget build(BuildContext context) {
    final u = SalesLayout(context);
    final title = u.l('Agent commissions', 'Kamisheni za mawakala');
    return FutureBuilder<CommissionLedger>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return u.page(title, [
            u.gap(100),
            const Center(child: CircularProgressIndicator()),
          ]);
        }
        if (!snapshot.hasData) {
          return u.page(title, [
            u.error(
              snapshot.error,
              retryAction: denied(snapshot.error) ? null : reload,
            ),
          ]);
        }
        final ledger = snapshot.requireData;
        final accounts = ledger.agents
            .where((a) => widget.agentId == null || a.id == widget.agentId)
            .toList();
        final history = ledger.history
            .where((r) => widget.agentId == null || widget.agentId == r.agentId)
            .toList();
        final names = {for (final a in accounts) a.id: a.name};
        int total(int Function(CommissionAccount) field) =>
            accounts.fold(0, (n, a) => n + field(a));
        return u.page(
          title,
          [
            if (accounts.isEmpty)
              u.info(
                Icons.group_outlined,
                u.l('No agents available', 'Hakuna mawakala'),
                u.l(
                  'Invite an agent to get started.',
                  'Alika wakala ili kuanza.',
                ),
              )
            else ...[
              u.box(
                u.col([
                  u.lane([
                    u.ico(Icons.account_balance_wallet_outlined, 22, white),
                    u.sp(9),
                    Expanded(
                      child: u.txt(
                        u.l('Outstanding', 'Bado kulipa'),
                        16,
                        white,
                        bold,
                      ),
                    ),
                  ]),
                  u.gap(12),
                  u.fit(u.txt(money(total((a) => a.amount)), 32, white, heavy)),
                  u.gap(17),
                  const Divider(height: 1, color: Color(0x42ffffff)),
                  u.gap(13),
                  u.lane([
                    Expanded(
                      child: u.fit(
                        u.txt(
                          u.l('Recorded payments', 'Malipo yaliyorekodiwa'),
                          14,
                          white,
                          reg,
                        ),
                      ),
                    ),
                    u.sp(12),
                    Flexible(
                      child: u.fit(
                        u.txt(money(total((a) => a.recorded)), 16, white, bold),
                      ),
                    ),
                  ]),
                ]),
                fill: const Color(0xff135ee8),
                x: 20,
                y: 20,
              ),
              u.gap(21),
              u.h(u.l('Voucher commissions', 'Kamisheni za vocha')),
              u.gap(11),
              for (final a in accounts) ...[
                u.box(
                  u.col([
                    u.lane([
                      u.disc(Icons.person_outline_rounded, d: 40),
                      u.sp(11),
                      Expanded(
                        child: u.col([
                          u.txt(a.name, 17, u.ink, bold),
                          u.gap(3),
                          u.txt(
                            u.l(
                              a.count == 1
                                  ? '1 redemption'
                                  : '${a.count} redemptions',
                              'Vocha zilizotumika · ${a.count}',
                            ),
                            13,
                            u.muted,
                            reg,
                          ),
                        ]),
                      ),
                      u.sp(8),
                      u.badge(
                        !a.active
                            ? u.l('Inactive', 'Hatumiki')
                            : a.rate == 0
                            ? u.l('Off', 'Imezimwa')
                            : '${_percent(a.rate)}%',
                        type: a.active && a.rate > 0 ? 0 : 1,
                      ),
                    ]),
                    u.gap(14),
                    u.line(),
                    u.lane([
                      Expanded(
                        child: u.fit(u.txt(money(a.amount), 21, u.ink, heavy)),
                      ),
                      if (a.active) ...[
                        u.sp(7),
                        Flexible(
                          child: u.secondary(
                            a.rate == 0
                                ? u.l('Set rate', 'Weka kiwango')
                                : u.l('Edit rate', 'Badili kiwango'),
                            onPressed: () => open(a),
                          ),
                        ),
                      ] else
                        u.gap(48),
                    ]),
                    if (a.amount > 0) ...[
                      u.gap(4),
                      u.primary(
                        u.l('Record payment', 'Rekodi malipo'),
                        ic: Icons.receipt_long_outlined,
                        onPressed: () => open(a, settlement: true),
                      ),
                    ],
                  ]),
                  x: 16,
                  y: 16,
                ),
                u.gap(12),
              ],
              u.note(
                Icons.info_outline_rounded,
                u.l(
                  'Commission applies when one active agent is assigned to the batch.',
                  'Kamisheni inapatikana ikiwa kundi la vocha lina wakala mmoja tu anayefanya kazi.',
                ),
              ),
              u.gap(23),
              u.h(u.l('Recent payments', 'Malipo ya karibuni')),
              u.gap(10),
              if (history.isEmpty)
                u.info(
                  Icons.receipt_long_outlined,
                  u.l('No payments recorded', 'Hakuna malipo yaliyorekodiwa'),
                  u.l(
                    'Record payments made outside WashaSpot.',
                    'Rekodi malipo yaliyofanywa nje ya WashaSpot.',
                  ),
                )
              else
                u.group([
                  for (final r in history)
                    u.pad(
                      u.lane([
                        Expanded(
                          child: u.col([
                            u.txt(names[r.agentId] ?? u.none, 15, u.ink, bold),
                            u.gap(4),
                            u.txt(
                              '${DateFormat('dd/MM/yy').format(r.date)} · ${r.reference}',
                              13,
                              u.muted,
                              reg,
                            ),
                          ]),
                        ),
                        u.sp(9),
                        Flexible(
                          child: u.fit(
                            u.txt(money(r.amount), 15, u.accent, bold),
                          ),
                        ),
                      ]),
                      0,
                      15,
                    ),
                ]),
            ],
          ],
          trailing: IconButton(
            onPressed: reload,
            tooltip: u.l('Refresh', 'Onyesha upya'),
            icon: u.ico(Icons.refresh_rounded, 24),
          ),
        );
      },
    );
  }
}

class _CommissionSheet extends StatefulWidget {
  const _CommissionSheet({required this.agent, required this.settlement});
  final CommissionAccount agent;
  final bool settlement;
  @override
  State<_CommissionSheet> createState() => _CommissionSheetState();
}

class _CommissionSheetState extends State<_CommissionSheet> {
  late final input = TextEditingController(
    text: widget.settlement ? '' : _percent(widget.agent.rate),
  );
  bool confirmed = false, busy = false;
  String? error;
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy) return;
    final value = input.text.trim();
    final agent = widget.agent;
    final rate = double.tryParse(value.replaceAll(',', '.'));
    if (widget.settlement) {
      if (!RegExp(r'^[a-zA-Z0-9][a-zA-Z0-9._/-]{2,63}$').hasMatch(value)) {
        setState(() => error = 'reference');
        return;
      }
      if (!confirmed) {
        setState(() => error = 'confirm');
        return;
      }
    } else if (!RegExp(r'^[0-9]{1,3}([.,][0-9]{1,2})?$').hasMatch(value) ||
        rate == null ||
        rate > 100) {
      setState(() => error = 'rate');
      return;
    }
    final repo = context.read<CommissionRepository>();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (widget.settlement) {
        await repo.recordExternal(agent, value);
      } else {
        await repo.changeRate(agent, (rate! * 100).round());
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = denied(e)
              ? 'denied'
              : e is OwnerRepositoryException
              ? e.apiCode ?? 'unknown'
              : 'unknown';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = SalesLayout(context);
    final record = widget.settlement;
    final a = widget.agent;
    return PopScope(
      canPop: !busy,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            19,
            0,
            19,
            20 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: u.col([
            u.lane([
              Expanded(
                child: u.txt(
                  record
                      ? u.l('Record payment', 'Rekodi malipo')
                      : u.l('Commission rate', 'Kiwango cha kamisheni'),
                  22,
                  u.ink,
                  heavy,
                ),
              ),
              CloseButton(
                onPressed: busy ? null : () => Navigator.pop(context),
              ),
            ]),
            u.gap(10),
            u.banner(
              record ? Icons.receipt_long_outlined : Icons.percent_rounded,
              a.name,
              record
                  ? money(a.amount)
                  : u.l(
                      'New redemptions only. Use 0 to turn off.',
                      'Kwa vocha zitakazotumika kuanzia sasa. Weka 0 ili kuzima.',
                    ),
            ),
            u.gap(18),
            u.field(
              record
                  ? u.l('Payment reference', 'Kumbukumbu ya malipo')
                  : u.l('Percentage (%)', 'Asilimia (%)'),
              input,
              enabled: !busy,
              keyboardType: record
                  ? TextInputType.text
                  : const TextInputType.numberWithOptions(decimal: true),
            ),
            if (record) ...[
              u.note(
                Icons.info_outline_rounded,
                u.l(
                  'WashaSpot records this payment. No money will be sent.',
                  'WashaSpot itaweka rekodi tu. Hakuna pesa itakayotumwa.',
                ),
              ),
              u.gap(10),
              CheckboxListTile(
                value: confirmed,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                onChanged: busy ? null : (v) => setState(() => confirmed = v!),
                title: u.txt(
                  u.l(
                    'I already paid ${money(a.amount)}',
                    'Nimelipa ${money(a.amount)}',
                  ),
                  15,
                  u.ink,
                  bold,
                ),
              ),
            ],
            if (error != null)
              u.pad(
                u.txt(
                  switch (error) {
                    'rate' => u.l(
                      'Enter 0–100, up to two decimals.',
                      'Weka 0–100, hadi desimali mbili.',
                    ),
                    'reference' => u.l(
                      'Use 3–64 letters, numbers or . / _ -',
                      'Tumia herufi, tarakimu au . / _ - kati ya 3 na 64.',
                    ),
                    'confirm' => u.l(
                      'Confirm the payment first.',
                      'Thibitisha malipo kwanza.',
                    ),
                    'denied' => u.l('Access restricted', 'Huna ruhusa'),
                    'COMMISSION_CHANGED' => u.l(
                      'Details changed. Close and refresh.',
                      'Taarifa zimebadilika. Funga na uonyeshe upya.',
                    ),
                    'SETTLEMENT_REFERENCE_USED' => u.l(
                      'Reference already recorded.',
                      'Kumbukumbu hii imetumika.',
                    ),
                    _ => u.l(
                      'Unconfirmed. Refresh before trying again.',
                      'Haijathibitishwa. Onyesha upya kabla ya kujaribu tena.',
                    ),
                  },
                  14,
                  u.v.danger,
                ),
                0,
                10,
              ),
            u.gap(12),
            u.primary(
              record
                  ? u.l('Save record', 'Hifadhi rekodi')
                  : u.l('Save rate', 'Hifadhi kiwango'),
              loading: busy,
              onPressed: submit,
            ),
          ]),
        ),
      ),
    );
  }
}
