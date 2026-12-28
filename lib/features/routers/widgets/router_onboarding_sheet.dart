import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../app/washaspot_theme.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/primary_button.dart';
import 'router_connection_sheet.dart';

class RouterOnboardingSheet extends StatefulWidget {
  const RouterOnboardingSheet({super.key, required this.routerId});

  final String routerId;

  @override
  State<RouterOnboardingSheet> createState() => _RouterOnboardingSheetState();
}

class _RouterOnboardingSheetState extends State<RouterOnboardingSheet> {
  RouterOnboarding? _onboarding;
  String? _command;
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
    setState(() {
      _working = true;
      _errorKey = null;
    });
    try {
      final result = await context
          .read<RouterSetupRepository>()
          .startRouterOnboarding(widget.routerId);
      if (!mounted) return;
      setState(() {
        _onboarding = result;
        _command = result.command;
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
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => RouterConnectionSheet(routerId: widget.routerId),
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

  Future<void> _copyCommand() async {
    final command = _command;
    if (command == null) return;
    await Clipboard.setData(ClipboardData(text: command));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.read(context).text('routerCommandCopied')),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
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
    final hasCommand = _command != null && status == 'PENDING' && !expired;
    final waitingForClaim = status == 'PENDING' && !hasCommand && !expired;

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.82,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      strings.text(
                        automaticUnavailable
                            ? 'routerConnectionSettings'
                            : 'routerAutomaticSetup',
                      ),
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!initialLoadFailed)
                        NoticeCard(
                          title: strings.text(
                            readyToCheck
                                ? installed
                                      ? 'routerPeerInstalled'
                                      : 'routerConnectionReadyForCheck'
                                : claimed
                                ? 'routerPairingReceived'
                                : automaticUnavailable
                                ? 'routerConnectionSettings'
                                : 'routerSetupOnePaste',
                          ),
                          message: strings.text(
                            readyToCheck
                                ? 'routerPeerNeedsVerification'
                                : claimed
                                ? 'routerPeerInstalling'
                                : automaticUnavailable
                                ? 'routerOnboardingUnavailable'
                                : 'routerSetupOnePasteHint',
                          ),
                          color: readyToCheck
                              ? context.ownerColors.success
                              : context.ownerColors.warning,
                          surface: readyToCheck
                              ? context.ownerColors.successSurface
                              : context.ownerColors.warningSurface,
                          icon: readyToCheck
                              ? Icons.check_circle_outline_rounded
                              : Icons.router_outlined,
                        ),
                      if (onboarding?.managementIp case final ip?) ...[
                        const SizedBox(height: 16),
                        Text(
                          '${strings.text('routerManagementIp')}: $ip',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                      if (status == 'PENDING' && expired) ...[
                        const SizedBox(height: 12),
                        Text(strings.text('routerPairingExpired')),
                      ],
                      if (hasCommand) ...[
                        const SizedBox(height: 18),
                        Text(
                          strings.text('routerPasteCommand'),
                          style: theme.textTheme.labelLarge,
                        ),
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surface,
                            border: Border.all(
                              color: theme.colorScheme.outline,
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: SelectableText(
                            _command!,
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      ],
                      if (onboarding?.lastErrorCode case final error?) ...[
                        const SizedBox(height: 12),
                        Text(
                          strings.text(switch (error) {
                            'ROUTER_PEER_INSTALL_FAILED' =>
                              'routerPeerInstallFailed',
                            'ROUTER_PEER_READ_FAILED' =>
                              'routerPeerInstallFailed',
                            'ROUTER_PEER_ROUTE_FAILED' =>
                              'routerPeerInstallFailed',
                            'ROUTER_PEER_KEY_CONFLICT' =>
                              'routerPairingConflict',
                            'ROUTER_PEER_SAVE_FAILED' => 'routerPeerSaveFailed',
                            'ROUTER_CONNECTION_CONFLICT' =>
                              'routerPairingConflict',
                            _ => 'routerPairingPending',
                          }),
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                      ],
                      if (_errorKey case final error?) ...[
                        const SizedBox(height: 12),
                        Text(
                          strings.text(error),
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (_working) const LinearProgressIndicator(),
              PrimaryButton(
                label: strings.text(
                  readyToCheck
                      ? 'verifyRouterNow'
                      : initialLoadFailed
                      ? 'retry'
                      : claimed
                      ? 'refreshCheckResults'
                      : hasCommand
                      ? 'copyRouterCommand'
                      : waitingForClaim
                      ? 'refreshCheckResults'
                      : automaticUnavailable
                      ? 'manualRouterSetup'
                      : status == 'PENDING'
                      ? 'restartRouterSetup'
                      : 'startRouterSetup',
                ),
                enabled: !_working,
                isLoading: _working,
                onPressed: readyToCheck
                    ? () => Navigator.of(context).pop(true)
                    : initialLoadFailed
                    ? _refresh
                    : claimed
                    ? _refresh
                    : automaticUnavailable
                    ? _manualSetup
                    : hasCommand
                    ? _copyCommand
                    : waitingForClaim
                    ? _refresh
                    : _start,
              ),
              const SizedBox(height: 8),
              if (waitingForClaim)
                Center(
                  child: TextButton(
                    onPressed: _working ? null : _start,
                    child: Text(strings.text('restartRouterSetup')),
                  ),
                ),
              if (!automaticUnavailable)
                Center(
                  child: TextButton(
                    onPressed: _working ? null : _manualSetup,
                    child: Text(strings.text('manualRouterSetup')),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
