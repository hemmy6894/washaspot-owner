import '../../sites/location_layout.dart';

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../core/data/owner_repositories.dart';
import '../router_setup_command.dart';
import 'guest_wireless_options.dart';
import 'router_certificate_option.dart';
import 'router_connection_sheet.dart';

class RouterOnboardingSheet extends StatefulWidget {
  const RouterOnboardingSheet({
    super.key,
    required this.routerId,
    this.caption,
  });

  final String routerId;
  final String? caption;

  @override
  State<RouterOnboardingSheet> createState() => _RouterOnboardingSheetState();
}

class _RouterOnboardingSheetState extends State<RouterOnboardingSheet> {
  RouterOnboarding? _onboarding;
  String? _command;
  String? _testCode;
  bool _includeGuest = false;
  bool _allowRestart = false;
  bool _includeSsl = false;
  final _wireless = GuestWirelessDraft();
  String? _errorKey;
  Timer? _poller;
  bool _working = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _wireless.name.dispose();
    _poller?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (_working) return;
    setState(() => _working = true);
    try {
      final result = await context
          .read<RouterSetupRepository>()
          .fetchRouterOnboarding(widget.routerId);
      if (!mounted) return;
      setState(() {
        if (result.routerId == widget.routerId) _wireless.load(result);
        if (!result.restartSetupAvailable) _allowRestart = false;
        _onboarding = result;
        _errorKey = null;
      });
      _updatePoller();
    } on OwnerRepositoryException catch (error) {
      if (mounted) setState(() => _errorKey = error.messageKey);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _start() async {
    if (_working) return;
    if (_includeGuest && !_wireless.valid) {
      setState(() => _wireless.showError = true);
      return;
    }
    setState(() {
      _working = true;
      _errorKey = null;
    });
    try {
      final repo = context.read<RouterSetupRepository>();
      if (_includeGuest &&
          (repo is! GuestSetupRepository ||
              _onboarding?.guestSetupAvailable != true ||
              _onboarding?.routerId != widget.routerId)) {
        throw const OwnerRepositoryException('guestSetupWait');
      }
      final result = _includeGuest
          ? await (repo as GuestSetupRepository).prepareGuestSetup(
              widget.routerId,
              pairing: true,
              allowRestart: _allowRestart,
              wifiMode: _wireless.mode,
              wifiSsid: _wireless.ssid,
            )
          : await repo.startRouterOnboarding(
              widget.routerId,
              allowRestart: _allowRestart,
            );
      if (result.routerId != widget.routerId ||
          result.allowRestart != _allowRestart) {
        throw const OwnerRepositoryException('invalidApiResponse');
      }
      if (!mounted) return;
      setState(() {
        _onboarding = result;
        _command = result.command;
        _testCode = result.testCode;
      });
      _updatePoller();
    } on OwnerRepositoryException catch (error) {
      if (mounted) setState(() => _errorKey = error.messageKey);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  void _updatePoller() {
    final status = _onboarding?.status;
    final expiry = DateTime.tryParse(_onboarding?.expiresAt ?? '');
    if (status == 'CLAIMED' ||
        status == 'MANUAL_CLAIMED' ||
        (status == 'PENDING' &&
            (expiry == null || expiry.isAfter(DateTime.now())))) {
      _poller ??= Timer.periodic(const Duration(seconds: 5), (_) => _refresh());
    } else {
      _poller?.cancel();
      _poller = null;
    }
  }

  Future<void> _manualSetup() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => RouterConnectionSheet(
          routerId: widget.routerId,
          caption: widget.caption,
        ),
      ),
    );
    if (saved == true && mounted) {
      await _refresh();
      if (mounted &&
          (_onboarding?.status == 'PEER_INSTALLED' ||
              (_onboarding?.connectionConfigured == true &&
                  const [
                    'NOT_STARTED',
                    'MANUAL_OVERRIDE',
                  ].contains(_onboarding?.status)))) {
        Navigator.of(context).pop(true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final u = LocationLayout(context);
    final onboarding = _onboarding;
    final status = onboarding?.status ?? 'NOT_STARTED';
    final installed = status == 'PEER_INSTALLED';
    final readyToCheck =
        installed ||
        (onboarding?.connectionConfigured == true &&
            const ['NOT_STARTED', 'MANUAL_OVERRIDE'].contains(status));
    final automaticUnavailable =
        onboarding?.automaticSetupAvailable == false ||
        _errorKey == 'routerOnboardingUnavailable';
    final initialLoadFailed =
        onboarding == null && _errorKey != null && !automaticUnavailable;
    final claimed = status == 'CLAIMED' || status == 'MANUAL_CLAIMED';
    final expiry = DateTime.tryParse(onboarding?.expiresAt ?? '');
    final expired = expiry != null && expiry.isBefore(DateTime.now());
    final command =
        _command?.trim().isNotEmpty == true && status == 'PENDING' && !expired
        ? routerSetupCommand(_command!, includeSsl: _includeSsl)
        : null;
    final hasCommand = command != null;
    final waitingForClaim = status == 'PENDING' && !hasCommand && !expired;

    final t = strings.text;
    final canSetUp =
        onboarding != null &&
        !readyToCheck &&
        !claimed &&
        !automaticUnavailable;
    final message = onboarding?.lastErrorCode;
    return u.sheet(u.l('Automatic setup', 'Usanidi otomatiki'), [
      if (widget.caption != null) ...[u.contextRow(widget.caption!), u.gap(13)],
      if (readyToCheck || claimed)
        u.banner(
          readyToCheck ? Icons.check_rounded : Icons.schedule,
          t(
            readyToCheck
                ? installed
                      ? 'routerPeerInstalled'
                      : 'routerConnectionReadyForCheck'
                : 'routerPairingReceived',
          ),
          t(
            readyToCheck
                ? 'routerPeerNeedsVerification'
                : 'routerPeerInstalling',
          ),
          warn: claimed,
        )
      else if (automaticUnavailable)
        u.note(Icons.info_outline, t('routerOnboardingUnavailable'), warn: true)
      else if (canSetUp) ...[
        u.instruction(
          1,
          u.l(
            'Use a computer on this router’s network.',
            'Tumia kompyuta kwenye mtandao wa ruta hii.',
          ),
        ),
        u.instruction(
          2,
          u.l(
            'In WebFig, open Terminal and paste the command once.',
            'Fungua Terminal kwenye WebFig na ubandike amri mara moja.',
          ),
        ),
        u.instruction(
          3,
          u.l(
            'Return here to check the connection.',
            'Rudi hapa kukagua muunganisho.',
          ),
        ),
        u.gap(13),
        RouterCertificateOption(
          selected: _includeSsl,
          onChanged: _working
              ? null
              : (value) => setState(() => _includeSsl = value),
        ),
        if (!hasCommand && onboarding.restartSetupAvailable)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _allowRestart,
            onChanged: _working
                ? null
                : (value) => setState(() => _allowRestart = value ?? false),
            title: Text(
              u.l(
                'Allow remote restart',
                'Ruhusu kuanzisha ruta upya kwa mbali',
              ),
            ),
            subtitle: Text(
              u.l(
                'Optional. Only the account owner can request a restart.',
                'Si lazima. Mmiliki wa akaunti pekee anaweza kuomba ruta ianze upya.',
              ),
            ),
          ),
        if (!hasCommand && onboarding.guestSetupAvailable)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _includeGuest,
            onChanged: _working
                ? null
                : (value) => setState(() => _includeGuest = value ?? false),
            title: Text(t('guestInstall')),
            subtitle: Text(t('guestInstallScope')),
          ),
        if (!hasCommand && onboarding.guestSetupAvailable && _includeGuest)
          GuestWirelessOptions(draft: _wireless, busy: _working),
        u.note(
          Icons.lock_outline,
          u.l('Keep the command private.', 'Weka amri hii kwa siri.'),
        ),
        if (hasCommand)
          ExpansionTile(
            title: Text(t('routerPasteCommand')),
            children: [SelectableText(command)],
          ),
        if (waitingForClaim)
          u.note(Icons.schedule, t('routerPairingPending'), warn: true),
      ],
      if (onboarding?.managementIp case final ip?) ...[
        u.gap(10),
        u.txt('${t("routerManagementIp")}: $ip', 14, u.muted),
      ],
      if (status == 'PENDING' && expired)
        u.txt(t('routerPairingExpired'), 15, u.v.warning),
      if (_testCode != null && !expired)
        SelectableText(t('wifiSetupTest', {'code': _testCode!})),
      if (message != null)
        u.txt(
          t(switch (message) {
            'ROUTER_PEER_INSTALL_FAILED' ||
            'ROUTER_PEER_READ_FAILED' ||
            'ROUTER_PEER_ROUTE_FAILED' => 'routerPeerInstallFailed',
            'ROUTER_PEER_KEY_CONFLICT' ||
            'ROUTER_CONNECTION_CONFLICT' => 'routerPairingConflict',
            'ROUTER_PEER_SAVE_FAILED' => 'routerPeerSaveFailed',
            _ => 'routerPairingPending',
          }),
          15,
          u.v.danger,
        ),
      if (_errorKey != null &&
          !(_errorKey == 'routerOnboardingUnavailable' && automaticUnavailable))
        u.txt(t(_errorKey!), 15, u.v.danger),
      u.gap(22),
      u.primary(
        t(
          readyToCheck
              ? 'verifyRouterNow'
              : initialLoadFailed
              ? 'retry'
              : claimed || waitingForClaim
              ? 'refreshCheckResults'
              : automaticUnavailable
              ? 'manualRouterSetup'
              : hasCommand
              ? 'copyRouterCommand'
              : status == 'PENDING'
              ? 'restartRouterSetup'
              : 'startRouterSetup',
        ),
        ic: hasCommand ? Icons.copy_rounded : null,
        loading: _working,
        onPressed: readyToCheck
            ? () => Navigator.pop(context, true)
            : initialLoadFailed || claimed || waitingForClaim
            ? _refresh
            : automaticUnavailable
            ? _manualSetup
            : hasCommand
            ? () => copyRouterCommand(context, command)
            : _start,
      ),
      if (waitingForClaim)
        u.secondary(
          t('restartRouterSetup'),
          onPressed: _working ? null : _start,
        ),
      if (hasCommand)
        u.secondary(
          u.l('Check connection', 'Kagua muunganisho'),
          onPressed: _working ? null : _refresh,
        )
      else if (!automaticUnavailable)
        u.secondary(
          t('manualRouterSetup'),
          onPressed: _working ? null : _manualSetup,
        ),
    ], busy: _working);
  }
}
