import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_controller.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/owner_app_bar.dart';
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
        _settings = result;
        if (result == null || (vouchers != null && vouchers != result.vouchers)) {
          _error = 'RELOAD';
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
    final ui = OwnerLayout(context);
    final l = ui.l;
    final state = _settings;
    final name = context.watch<AppController>().owner?.businessName;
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
        'Waiting for WashaSpot approval',
        'Inasubiri idhini ya WashaSpot',
      ),
      'UNAVAILABLE' => l(
        'Saved. Mobile payments are unavailable.',
        'Imehifadhiwa. Malipo ya simu hayapatikani.',
      ),
      'PAUSED' => l('Payments paused', 'Malipo yamesitishwa'),
      _ => l(
        'Connect your merchant account.',
        'Unganisha akaunti yako ya biashara.',
      ),
    };
    return Scaffold(
      appBar: OwnerAppBar(
        title: l('Customer payments', 'Malipo ya wateja'),
        actions: [
          IconButton(
            tooltip: l('Refresh', 'Onyesha upya'),
            onPressed: _busy ? null : () => _refresh(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 26),
          children: [
            if (_busy) const LinearProgressIndicator(),
            if (_error != null)
              ui.box(
                ui.col([
                  ui.txt(_errorText(ui, _error!), 15, ui.v.danger),
                  ui.secondary(
                    l('Try again', 'Jaribu tena'),
                    onPressed: () => _refresh(),
                  ),
                ]),
              ),
            if (state != null) ...[
              ui.gap(10),
              ui.txt(
                [?name, l('All locations', 'Maeneo yote')].join(' · '),
                14,
                ui.muted,
              ),
              ui.gap(14),
              ui.box(
                ui.col([
                  ui.lane([
                    ui.disc(Icons.account_balance_wallet_outlined, d: 46),
                    ui.sp(12),
                    Expanded(
                      child: ui.col([
                        ui.txt('PalmPesa', 21, ui.ink, heavy),
                        ui.txt(
                          l('Mobile money', 'Malipo kwa simu'),
                          14,
                          ui.muted,
                        ),
                      ]),
                    ),
                  ]),
                  ui.gap(16),
                  ui.box(
                    ui.lane([
                      ui.ico(
                        ready
                            ? Icons.check_circle_outline_rounded
                            : Icons.info_outline_rounded,
                        21,
                        ready
                            ? ui.v.success
                            : rejected
                            ? ui.v.danger
                            : ui.muted,
                      ),
                      ui.sp(9),
                      Expanded(
                        child: ui.txt(
                          status,
                          14,
                          ready
                              ? ui.v.success
                              : rejected
                              ? ui.v.danger
                              : ui.ink,
                        ),
                      ),
                    ]),
                    x: 12,
                    y: 12,
                    r: 13,
                    shadow: false,
                    fill: ready
                        ? ui.v.successSurface
                        : rejected
                        ? ui.v.dangerSurface
                        : ui.t.scaffoldBackgroundColor,
                  ),
                  if (connected) ...[
                    ui.gap(8),
                    Material(
                      type: MaterialType.transparency,
                      child: SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: ui.txt(
                          l('Online payments', 'Malipo mtandaoni'),
                          16,
                          ui.ink,
                          bold,
                        ),
                        value: state.enabled && !rejected,
                        onChanged: manage && !rejected
                            ? (v) => _edit(
                                v
                                    ? GatewayAction.enable
                                    : GatewayAction.disable,
                              )
                            : null,
                      ),
                    ),
                  ],
                  if (state.canManage) ...[
                    ui.gap(14),
                    ui.primary(
                      connected
                          ? l('Replace credentials', 'Badilisha taarifa')
                          : l('Connect PalmPesa', 'Unganisha PalmPesa'),
                      ic: connected ? Icons.key_rounded : Icons.link_rounded,
                      onPressed: manage
                          ? () => _edit(GatewayAction.connect)
                          : null,
                    ),
                    if (connected)
                      TextButton(
                        onPressed: manage
                            ? () => _edit(GatewayAction.disconnect)
                            : null,
                        child: ui.txt(
                          l('Disconnect', 'Tenganisha'),
                          15,
                          ui.v.danger,
                          bold,
                        ),
                      ),
                  ],
                ]),
              ),
              ui.gap(14),
              ui.box(
                Material(
                  type: MaterialType.transparency,
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: ui.disc(Icons.confirmation_number_outlined),
                    title: ui.txt(l('Vouchers', 'Vocha'), 16, ui.ink, bold),
                    subtitle: !state.canIssue && !state.vouchers
                        ? ui.txt(
                            l(
                              'Verify guest Wi-Fi first.',
                              'Hakiki Wi-Fi ya wageni kwanza.',
                            ),
                            13,
                            ui.muted,
                          )
                        : null,
                    value: state.vouchers,
                    onChanged: manage && (state.vouchers || state.canIssue)
                        ? (v) => _refresh(vouchers: v)
                        : null,
                  ),
                ),
                y: 8,
              ),
              if (!state.canManage) ...[
                ui.gap(16),
                ui.txt(
                  l(
                    'Only the account owner can change payments.',
                    'Mmiliki wa akaunti pekee ndiye anayeweza kubadilisha malipo.',
                  ),
                  14,
                  ui.muted,
                ),
              ],
            ],
          ],
        ),
      ),
    );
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
  }) => TextField(
    controller: controller,
    enabled: !_busy,
    obscureText: true,
    autocorrect: false,
    enableSuggestions: false,
    enableIMEPersonalizedLearning: false,
    autofillHints: null,
    textInputAction: last ? TextInputAction.done : TextInputAction.next,
    onSubmitted: last ? (_) => _submit() : null,
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: Icon(last ? Icons.lock_outline_rounded : Icons.key_rounded),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final ui = OwnerLayout(context);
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
            ui.txt(hint, 14, ui.muted),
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
              _connecting ? l('Check and save', 'Kagua na hifadhi') : title,
              onPressed: _busy ? null : _submit,
              loading: _busy,
            ),
          ]),
        ),
      ),
    );
  }
}
