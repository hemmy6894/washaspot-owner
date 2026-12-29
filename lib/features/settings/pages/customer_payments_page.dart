import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/data/owner_repositories.dart';
import '../settings_layout.dart' show SettingsLayout;
import '../../../shared/widgets/owner_layout.dart';

class CustomerPaymentsPage extends StatefulWidget {
  const CustomerPaymentsPage({super.key});

  @override
  State<CustomerPaymentsPage> createState() => _CustomerPaymentsPageState();
}

class _CustomerPaymentsPageState extends State<CustomerPaymentsPage> {
  CustomerPaymentSettings? _settings;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  CustomerPaymentsRepository? get _repository {
    final r = context.read<OwnerSettingsRepository>();
    return r is CustomerPaymentsRepository
        ? r as CustomerPaymentsRepository
        : null;
  }

  Future<void> _refresh({bool? vouchers}) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await _repository?.customerPayments(vouchers: vouchers);
      if (!mounted) return;
      setState(() {
        if (result == null ||
            (vouchers != null && vouchers != result.vouchers)) {
          _error = 'RELOAD';
        } else {
          _settings = result;
        }
      });
    } on OwnerRepositoryException catch (e) {
      if (mounted) setState(() => _error = e.apiCode ?? 'RELOAD');
    } catch (_) {
      if (mounted) setState(() => _error = 'RELOAD');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _edit(GatewayAction action) async {
    final repo = _repository;
    final settings = _settings;
    if (_busy || repo == null || settings == null || !settings.canManage) {
      return;
    }
    final result = await showModalBottomSheet<CustomerPaymentSettings>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: false,
      enableDrag: false,
      builder: (_) =>
          _GatewayForm(repository: repo, action: action, current: settings),
    );
    if (!mounted) return;
    if (result != null) {
      setState(() {
        _settings = result;
        _error = null;
      });
    } else {
      await _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ui = SettingsLayout(context);
    final l = ui.l;
    final state = _settings;

    final connected = state?.id != null;
    final manage = state?.canManage == true && !_busy && _error == null;
    final ready = state?.status == 'READY';
    final rejected = state?.status == 'REPLACE_KEYS';
    final status = switch (state?.status) {
      'READY' =>
        state!.paymentConfirmed
            ? l('Payment confirmed', 'Malipo yamethibitishwa')
            : l('Awaiting first payment', 'Inasubiri malipo ya kwanza'),
      'REPLACE_KEYS' => l(
        'PalmPesa rejected these credentials. Replace them to continue.',
        'PalmPesa imekataa taarifa hizi. Weka mpya ili uendelee.',
      ),
      'PENDING_APPROVAL' => l(
        'Waiting for WashaSpot approval. Guests can’t pay online yet.',
        'Inasubiri idhini ya WashaSpot. Wageni bado hawawezi kulipa mtandaoni.',
      ),
      'UNAVAILABLE' => l(
        'PalmPesa saved. Guests can’t pay online yet. Ask WashaSpot to check setup.',
        'PalmPesa imehifadhiwa. Wageni bado hawawezi kulipa mtandaoni. Wasiliana na WashaSpot.',
      ),
      'PAUSED' => l('Payments paused', 'Malipo yamesitishwa'),
      _ => l(
        'Connect your merchant account.',
        'Unganisha akaunti yako ya biashara.',
      ),
    };
    return ui.page(ui.customer, [
      ui.lane([
        ui.ico(Icons.place_outlined),
        ui.sp(6),
        Expanded(
          child: ui.txt(l('All locations', 'Maeneo yote'), 15, ui.muted),
        ),
        IconButton(
          tooltip: l('Refresh', 'Onyesha upya'),
          onPressed: _busy ? null : () => _refresh(),
          icon: ui.ico(Icons.refresh_rounded),
        ),
      ]),
      ui.gap(10),
      if (_busy) const LinearProgressIndicator(),
      if (_error != null)
        ui.box(
          ui.col([
            ui.txt(_errorText(ui, _error!), 15, ui.v.danger),
            ui.secondary(ui.retry, onPressed: () => _refresh()),
          ]),
        ),
      if (state != null && _error == null) ...[
        ui.box(
          ui.col([
            ui.lane([
              ui.disc(Icons.account_balance_wallet_outlined, d: 48),
              ui.sp(12),
              Expanded(
                child: ui.col([
                  ui.txt('PalmPesa', 21, ui.ink, heavy),
                  ui.gap(3),
                  ui.txt(l('Mobile money', 'Pesa kwa simu'), 14, ui.muted),
                ]),
              ),
              if (ready)
                Tooltip(message: status, child: ui.fit(ui.badge(ui.active))),
            ]),
            ui.gap(16),
            if (state.status == 'PENDING_APPROVAL')
              ui.banner(
                Icons.schedule_rounded,
                l('Approval pending', 'Inasubiri idhini'),
                status,
                warn: true,
              )
            else if (ready && state.paymentConfirmed)
              ui.note(Icons.check_circle_outline_rounded, status)
            else
              ui.note(
                Icons.info_outline_rounded,
                status,
                warn: rejected || state.status == 'UNAVAILABLE',
              ),
            if (connected) ...[
              ui.gap(8),
              Material(
                type: MaterialType.transparency,
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: ui.txt(
                    state.status == 'UNAVAILABLE' ||
                            state.status == 'PENDING_APPROVAL'
                        ? l('Allow online payments', 'Ruhusu malipo mtandaoni')
                        : l('Online payments', 'Malipo mtandaoni'),
                    16,
                    ui.ink,
                    bold,
                  ),
                  value: state.enabled && !rejected,
                  onChanged: manage && !rejected
                      ? (v) => _edit(
                          v ? GatewayAction.enable : GatewayAction.disable,
                        )
                      : null,
                ),
              ),
            ],
            if (state.canManage) ...[
              if (connected) ...[
                ui.line(),
                ui.tap(
                  ui.menu(
                    Icons.key_outlined,
                    l('Replace credentials', 'Badilisha taarifa'),
                  ),
                  manage ? () => _edit(GatewayAction.connect) : null,
                ),
                ui.line(),
                ui.tap(
                  ui.menu(
                    Icons.link_off_rounded,
                    l('Disconnect', 'Tenganisha'),
                    red: true,
                  ),
                  manage ? () => _edit(GatewayAction.disconnect) : null,
                ),
              ] else ...[
                ui.gap(16),
                ui.primary(
                  l('Connect PalmPesa', 'Unganisha PalmPesa'),
                  ic: Icons.link_rounded,
                  onPressed: manage ? () => _edit(GatewayAction.connect) : null,
                ),
              ],
            ],
          ]),
          y: 14,
        ),
        ui.gap(16),
        ui.box(
          Material(
            type: MaterialType.transparency,
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: ui.txt(l('Vouchers', 'Vocha'), 16, ui.ink, bold),
              subtitle: !state.canIssue
                  ? ui.txt(
                      l(
                        'Verify guest Wi-Fi first.',
                        'Hakiki Wi-Fi ya wageni kwanza.',
                      ),
                      13,
                      ui.muted,
                    )
                  : ui.txt(
                      l(
                        'Issue new vouchers at verified locations.',
                        'Toa vocha mpya katika maeneo yaliyohakikiwa.',
                      ),
                      13,
                      ui.muted,
                    ),
              value: state.vouchers,
              onChanged: manage && (state.vouchers || state.canIssue)
                  ? (v) => _refresh(vouchers: v)
                  : null,
            ),
          ),
          y: 8,
        ),
        ui.gap(16),
        ui.note(
          Icons.info_outline_rounded,
          state.canManage
              ? l('Your subscription is separate.', 'Usajili wako ni tofauti.')
              : l(
                  'Only the account owner can change payments.',
                  'Mmiliki wa akaunti pekee ndiye anayeweza kubadilisha malipo.',
                ),
        ),
      ],
    ]);
  }
}

String _errorText(OwnerLayout ui, String code) {
  final l = ui.l;
  return switch (code) {
    'GATEWAY_PASSWORD_INVALID' => l(
      'Check your WashaSpot password.',
      'Hakiki nenosiri lako la WashaSpot.',
    ),
    'GATEWAY_TOKEN_INVALID' => l(
      'Check your PalmPesa API token.',
      'Hakiki tokeni ya API ya PalmPesa.',
    ),
    'GATEWAY_ACCOUNT_UNAVAILABLE' => l(
      'Check your account approval with PalmPesa.',
      'Hakiki idhini ya akaunti yako kwa PalmPesa.',
    ),
    'GATEWAY_UNAVAILABLE' => l(
      'Could not reach PalmPesa. Try again later.',
      'Imeshindikana kuwasiliana na PalmPesa. Jaribu tena baadaye.',
    ),
    'GATEWAY_HTTPS_REQUIRED' => l(
      'A secure connection is required.',
      'Muunganisho salama unahitajika.',
    ),
    'GATEWAY_CHANGED' => l(
      'Settings changed. Close and reload.',
      'Mipangilio imebadilika. Funga na upakie upya.',
    ),
    'VALIDATION_FAILED' => l(
      'Check the details and try again.',
      'Hakiki taarifa na ujaribu tena.',
    ),
    'OWNER_PERMISSION_DENIED' => l(
      'You cannot manage customer payments.',
      'Huna ruhusa ya kusimamia malipo ya wateja.',
    ),
    'OWNER_SUBSCRIPTION_EXPIRED' => l(
      'Renew your subscription to continue.',
      'Lipia upya usajili wako ili uendelee.',
    ),
    'AUTH_REQUIRED' || 'AUTH_INVALID' => l('Sign in again.', 'Ingia tena.'),
    'RATE_LIMITED' => l(
      'Please wait a minute and try again.',
      'Subiri dakika moja kisha ujaribu tena.',
    ),
    'ROUTER_INTEGRATION_DISABLED' => l(
      'Verify guest Wi-Fi first.',
      'Hakiki Wi-Fi ya wageni kwanza.',
    ),
    _ => l(
      'Could not confirm settings. Refresh to check.',
      'Mipangilio haijathibitishwa. Pakia upya ili ukague.',
    ),
  };
}

class _GatewayForm extends StatefulWidget {
  const _GatewayForm({
    required this.repository,
    required this.action,
    required this.current,
  });
  final CustomerPaymentsRepository repository;
  final GatewayAction action;
  final CustomerPaymentSettings current;
  @override
  State<_GatewayForm> createState() => _GatewayFormState();
}

class _GatewayFormState extends State<_GatewayForm> {
  final _token = TextEditingController();
  final _secret = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;
  bool get _connecting => widget.action == GatewayAction.connect;
  @override
  void dispose() {
    _token.dispose();
    _secret.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if ((_connecting && _token.text.trim().isEmpty) || _password.text.isEmpty) {
      setState(() => _error = 'VALIDATION_FAILED');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final response = await widget.repository.changeGuestGateway(
        action: widget.action,
        gatewayId: widget.current.id,
        password: _password.text,
        token: _connecting ? _token.text : null,
        signingSecret: _connecting ? _secret.text : null,
      );
      if (!mounted) return;
      _token.clear();
      _secret.clear();
      _password.clear();
      setState(() => _busy = false);
      Navigator.of(context).pop(response);
    } catch (e) {
      if (!mounted) return;
      _password.clear();
      setState(() {
        _busy = false;
        _error = e is OwnerRepositoryException
            ? e.apiCode ?? 'RELOAD'
            : 'RELOAD';
      });
    }
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool last = false,
  }) {
    final u = SettingsLayout(context);
    return u.col([
      u.txt(label, 14, u.ink, bold),
      u.gap(7),
      TextField(
        controller: controller,
        enabled: !_busy,
        obscureText: true,
        autocorrect: false,
        enableSuggestions: false,
        enableIMEPersonalizedLearning: false,
        autofillHints: null,
        textInputAction: last ? TextInputAction.done : TextInputAction.next,
        onSubmitted: last ? (_) => _submit() : null,
        decoration: u.decoration(
          last
              ? Icons.password_rounded
              : controller == _secret
              ? Icons.lock_outline_rounded
              : Icons.key_rounded,
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final ui = SettingsLayout(context);
    final l = ui.l;
    final title = switch (widget.action) {
      GatewayAction.connect =>
        widget.current.id == null
            ? l('Connect PalmPesa', 'Unganisha PalmPesa')
            : l('Replace credentials', 'Badilisha taarifa'),
      GatewayAction.enable => l('Enable payments', 'Washa malipo'),
      GatewayAction.disable => l('Pause payments', 'Sitisha malipo'),
      GatewayAction.disconnect => l(
        'Disconnect PalmPesa',
        'Tenganisha PalmPesa',
      ),
    };
    final hint = switch (widget.action) {
      GatewayAction.connect => l(
        'Paste your PalmPesa keys. This check is free.',
        'Bandika funguo za PalmPesa. Ukaguzi huu ni bure.',
      ),
      GatewayAction.enable => l(
        'Accept payments at all locations.',
        'Pokea malipo katika maeneo yote.',
      ),
      _ => l(
        'New payments stop at all locations. Pending payments can still finish.',
        'Malipo mapya yatasimama katika maeneo yote. Malipo yanayosubiri yanaweza kukamilika.',
      ),
    };
    return PopScope(
      canPop: !_busy,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            20 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: ui.col([
            ui.lane([
              Expanded(child: ui.txt(title, 22, ui.ink, heavy)),
              IconButton(
                onPressed: _busy ? null : () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
                tooltip: l('Close', 'Funga'),
              ),
            ]),
            ui.txt(
              _connecting && widget.current.id != null
                  ? 'PalmPesa  ·  ${ui.brand}'
                  : hint,
              15,
              ui.muted,
            ),
            if (_connecting) ...[
              ui.gap(20),
              _field(_token, l('API token', 'Tokeni ya API')),
              ui.gap(14),
              _field(
                _secret,
                l('Signing secret (optional)', 'Siri ya sahihi (hiari)'),
              ),
            ],
            ui.gap(14),
            _field(
              _password,
              l('WashaSpot password', 'Nenosiri la WashaSpot'),
              last: true,
            ),
            if (_error != null) ...[
              ui.gap(12),
              ui.txt(_errorText(ui, _error!), 14, ui.v.danger, bold),
            ],
            ui.gap(18),
            ui.primary(
              _connecting ? ui.save : title,
              ic: _connecting ? Icons.check_rounded : null,
              onPressed: _busy ? null : _submit,
              loading: _busy,
            ),
            ui.secondary(
              ui.cancel,
              onPressed: _busy ? null : () => Navigator.pop(context),
            ),
          ]),
        ),
      ),
    );
  }
}
