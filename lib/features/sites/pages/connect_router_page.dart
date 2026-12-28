import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_controller.dart';
import '../../../app/app_strings.dart';
import '../../../app/washaspot_theme.dart';
import '../../../core/data/owner_repositories.dart';
import '../../routers/pages/router_detail_page.dart';
import '../../routers/widgets/router_onboarding_sheet.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/owner_bottom_navigation.dart';
import '../../../shared/widgets/primary_button.dart';

class ConnectRouterPage extends StatefulWidget {
  const ConnectRouterPage({
    super.key,
    required this.siteName,
    this.siteId,
    this.existingRouterId,
    this.existingRouterName,
  });

  final String siteName;
  final String? siteId;
  final String? existingRouterId;
  final String? existingRouterName;

  @override
  State<ConnectRouterPage> createState() => _ConnectRouterPageState();
}

class _ConnectRouterPageState extends State<ConnectRouterPage> {
  int _setupState = 0;
  String? _routerId;
  String? _routerName;
  String? _verificationId;
  int _verificationStep = 0;
  int _verificationAttempt = 0;
  final Map<String, String> _verificationStatuses = {};
  String? _errorMessage;
  bool _isWorking = false;
  bool _allowExit = false;
  bool _connectionConfirmed = false;
  final String _idempotencyKey =
      'router-register-${DateTime.now().microsecondsSinceEpoch}';

  @override
  void initState() {
    super.initState();
    if (widget.existingRouterId != null) {
      _routerId = widget.existingRouterId;
      _routerName = widget.existingRouterName;
      _setupState = 5;
      _restoreChecks();
    }
  }

  Future<void> _restoreChecks() async {
    final routerId = _routerId;
    if (routerId == null) return;
    setState(() => _isWorking = true);
    try {
      final checks = await context
          .read<RouterSetupRepository>()
          .fetchCurrentVerifications(routerId);
      if (!mounted) return;
      setState(() {
        _verificationStatuses.clear();
        for (final check in checks) {
          final kind = _checkKind(check.kind);
          if (kind != null) _verificationStatuses[kind] = check.status;
        }
        const kinds = ['private-reachability', 'guest-sign-in', 'accounting'];
        final pending = checks.where((check) => check.status == 'PENDING');
        if (pending.isNotEmpty) {
          final check = pending.first;
          _verificationId = check.verificationId;
          _verificationStep = kinds.indexOf(_checkKind(check.kind) ?? '');
          if (_verificationStep < 0) _verificationStep = 0;
          _setupState = 2;
          return;
        }
        _verificationStep = kinds.indexWhere(
          (kind) => _verificationStatuses[kind] != 'PASSED',
        );
        if (_verificationStep < 0) {
          _verificationStep = 2;
          _setupState = 4;
        } else if (_verificationStatuses['private-reachability'] == 'PASSED' &&
            (_verificationStatuses['guest-sign-in'] == null ||
                (_verificationStatuses['guest-sign-in'] == 'PASSED' &&
                    _verificationStatuses['accounting'] == null))) {
          _setupState = 6;
        } else if (_verificationStatuses.isNotEmpty) {
          _setupState = 3;
        }
      });
    } on OwnerRepositoryException catch (error) {
      if (mounted) {
        setState(
          () => _errorMessage = AppStrings.read(context).text(error.messageKey),
        );
      }
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  String? _checkKind(String? value) => switch (value) {
    'PRIVATE_REACHABILITY' => 'private-reachability',
    'GUEST_SIGN_IN' => 'guest-sign-in',
    'ACCOUNTING' => 'accounting',
    'private-reachability' || 'guest-sign-in' || 'accounting' => value,
    _ => null,
  };

  Future<void> _register(
    String name,
    String model,
    String? serialNumber,
  ) async {
    if (name.trim().isEmpty || model.trim().isEmpty) {
      setState(
        () =>
            _errorMessage = AppStrings.read(context)
                .text('routerNameModelRequired'),
      );
      return;
    }
    final siteId = widget.siteId;
    if (siteId == null || siteId.isEmpty) {
      setState(
        () => _errorMessage = AppStrings.read(context).text('siteUnavailable'),
      );
      return;
    }
    setState(() {
      _isWorking = true;
      _errorMessage = null;
    });
    try {
      final router = await context.read<RouterSetupRepository>().registerRouter(
        siteId: siteId,
        displayName: name,
        model: model,
        serialNumber: serialNumber,
        idempotencyKey: _idempotencyKey,
      );
      if (mounted) {
        if (router.alreadyRegistered) {
          Navigator.of(context).pushReplacement<void, void>(
            MaterialPageRoute<void>(
              builder: (_) => RouterDetailPage(
                router: RouterSummary(
                  name: router.displayName,
                  site: router.siteId == siteId ? widget.siteName : '',
                  minutesSinceReport: 0,
                  routerId: router.routerId,
                  siteId: router.siteId,
                ),
              ),
            ),
          );
          return;
        }
        setState(() {
          _routerId = router.routerId;
          _routerName = router.displayName;
          _setupState = 5;
        });
      }
    } on OwnerRepositoryException catch (error) {
      if (mounted) {
        setState(
          () => _errorMessage = AppStrings.read(context).text(error.messageKey),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isWorking = false);
      }
    }
  }

  Future<void> _verifyOrRefresh() async {
    final routerId = _routerId;
    if (routerId == null) {
      return;
    }
    setState(() {
      _isWorking = true;
      _errorMessage = null;
    });
    try {
      final repository = context.read<RouterSetupRepository>();
      const checks = ['private-reachability', 'guest-sign-in', 'accounting'];
      final check = checks[_verificationStep];
      final result = _verificationId == null
          ? await repository.requestVerification(
              routerId: routerId,
              kind: check,
              idempotencyKey: '$_idempotencyKey-$check-$_verificationAttempt',
            )
          : await repository.fetchVerification(
              routerId: routerId,
              verificationId: _verificationId!,
            );
      if (mounted) {
        setState(() {
          _verificationStatuses[check] = result.status;
          if (result.status == 'PENDING') {
            _verificationId = result.verificationId;
            _setupState = 2;
          } else {
            _verificationId = null;
            if (result.status != 'PASSED') _verificationAttempt += 1;
            final allPassed = checks.every(
              (kind) => _verificationStatuses[kind] == 'PASSED',
            );
            if (allPassed) {
              _setupState = 4;
            } else {
              final privateFailed =
                  check == checks.first && result.status != 'PASSED';
              final nextUnchecked = checks.indexWhere(
                (kind) => !_verificationStatuses.containsKey(kind),
              );
              _verificationStep = privateFailed
                  ? 0
                  : nextUnchecked >= 0
                  ? nextUnchecked
                  : checks.indexWhere(
                      (kind) => _verificationStatuses[kind] != 'PASSED',
                    );
              _setupState =
                  _verificationStatuses['private-reachability'] == 'PASSED' &&
                      (_verificationStatuses['guest-sign-in'] == null ||
                          (_verificationStatuses['guest-sign-in'] == 'PASSED' &&
                              _verificationStatuses['accounting'] == null))
                  ? 6
                  : 3;
            }
          }
        });
      }
    } on OwnerRepositoryException catch (error) {
      if (mounted) {
        setState(
          () => _errorMessage = AppStrings.read(context).text(error.messageKey),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isWorking = false);
      }
    }
  }

  Future<void> _continueAuthorizedSetup() async {
    final routerId = _routerId;
    if (routerId == null) return;
    setState(() {
      _isWorking = true;
      _errorMessage = null;
    });
    try {
      final connection = await context
          .read<RouterSetupRepository>()
          .fetchRouterConnection(routerId);
      if (!mounted) return;
      if (!connection.configured) {
        setState(() => _isWorking = false);
        final saved = await showModalBottomSheet<bool>(
          context: context,
          isScrollControlled: true,
          builder: (_) => RouterOnboardingSheet(routerId: routerId),
        );
        if (!mounted || saved != true) return;
        _connectionConfirmed = true;
        _verificationAttempt += 1;
      } else {
        _connectionConfirmed = true;
      }
      setState(() => _setupState = 5);
    } on OwnerRepositoryException catch (error) {
      if (mounted) {
        setState(
          () => _errorMessage = AppStrings.read(context).text(error.messageKey),
        );
      }
    } finally {
      if (mounted && _isWorking) setState(() => _isWorking = false);
    }
  }

  Future<void> _checkPrivateConnection() async {
    final routerId = _routerId;
    if (routerId == null) return;
    if (_connectionConfirmed) {
      _verificationStep = 0;
      await _verifyOrRefresh();
      return;
    }
    setState(() {
      _isWorking = true;
      _errorMessage = null;
    });
    try {
      final connection = await context
          .read<RouterSetupRepository>()
          .fetchRouterConnection(routerId);
      if (!mounted) return;
      if (!connection.configured) {
        setState(() => _setupState = 1);
        return;
      }
      _connectionConfirmed = true;
      _verificationStep = 0;
      await _verifyOrRefresh();
    } on OwnerRepositoryException catch (error) {
      if (mounted) {
        setState(
          () => _errorMessage = AppStrings.read(context).text(error.messageKey),
        );
      }
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final title = switch (_setupState) {
      1 => strings.text('installerSetup'),
      2 || 7 => strings.text('checkingRouterSetup'),
      3 => strings.text('routerCheckResultsTitle'),
      4 => strings.text('routerReadyTitle'),
      5 => strings.text('connectYourRouter'),
      6 => strings.text('checkGuestWifi'),
      _ => strings.text('connectARouter'),
    };
    return PopScope(
      canPop: _setupState == 0 || _allowExit,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _backWithinSetup();
      },
      child: Scaffold(
        appBar: OwnerAppBar(
          title: title,
          showDivider: true,
          leading: _setupState == 0
              ? null
              : IconButton(
                  icon: const Icon(Icons.arrow_back),
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  onPressed: _backWithinSetup,
                ),
        ),
        bottomNavigationBar: OwnerBottomNavigation(
          selectedIndex: 1,
          hasAccess: context.watch<AppController>().hasSubscriptionAccess,
          onDestinationSelected: (index) {
            final app = context.read<AppController>();
            _exitSetup(onExited: () => app.requestTab(index));
          },
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_errorMessage case final error?) ...[
                  Text(
                    error,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                Expanded(
                  child: _setupState == 0
                      ? _RegistrationForm(
                          siteName: widget.siteName,
                          isWorking: _isWorking,
                          onContinue: _register,
                        )
                      : _SetupStateContent(
                          routerName: _routerName ?? strings.text('router'),
                          siteName: widget.siteName,
                          setupState: _setupState,
                          isWorking: _isWorking,
                          verificationStatuses: _verificationStatuses,
                          hasPendingVerification: _verificationId != null,
                          currentCheckStatus: switch (_verificationStep) {
                            0 => _verificationStatuses['private-reachability'],
                            1 => _verificationStatuses['guest-sign-in'],
                            2 => _verificationStatuses['accounting'],
                            _ => null,
                          },
                          backLabelKey: _setupState == 1
                              ? 'returnToConnectionCheck'
                              : widget.existingRouterId != null
                              ? 'backToRouterDetails'
                              : 'backToSites',
                          onContinue: _setupState == 1
                              ? _continueAuthorizedSetup
                              : _setupState == 5
                              ? _checkPrivateConnection
                              : _verifyOrRefresh,
                          onReturn: _backWithinSetup,
                          onInstaller: () => setState(() => _setupState = 1),
                          onViewChecks: () => setState(() => _setupState = 7),
                          onComplete: () {
                            final routerId = _routerId;
                            if (routerId == null) return;
                            if (widget.existingRouterId != null) {
                              _exitSetup(result: true);
                              return;
                            }
                            setState(() => _allowExit = true);
                            Navigator.of(context).pushReplacement<void, void>(
                              MaterialPageRoute<void>(
                                builder: (_) => RouterDetailPage(
                                  router: RouterSummary(
                                    name: _routerName ?? 'Router',
                                    site: widget.siteName,
                                    minutesSinceReport: 0,
                                    routerId: routerId,
                                    siteId: widget.siteId,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _backWithinSetup() {
    if (_setupState == 7) {
      setState(() => _setupState = 4);
    } else if (_setupState == 1 ||
        _setupState == 2 ||
        _setupState == 3 ||
        _setupState == 4 ||
        _setupState == 6) {
      setState(() => _setupState = 5);
    } else if (widget.existingRouterId != null) {
      _exitSetup(result: false);
    } else {
      _exitSetup();
    }
  }

  void _exitSetup({Object? result, VoidCallback? onExited}) {
    if (_allowExit) return;
    setState(() => _allowExit = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context).pop(result);
      onExited?.call();
    });
  }
}

class _RegistrationForm extends StatefulWidget {
  const _RegistrationForm({
    required this.siteName,
    required this.isWorking,
    required this.onContinue,
  });

  final String siteName;
  final bool isWorking;
  final Future<void> Function(String name, String model, String? serialNumber)
  onContinue;

  @override
  State<_RegistrationForm> createState() => _RegistrationFormState();
}

class _RegistrationFormState extends State<_RegistrationForm> {
  final _name = TextEditingController();
  final _model = TextEditingController();
  final _serial = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _model.dispose();
    _serial.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        Text(
          strings.text('registerEquipmentDescription'),
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 6,
          children: [
            for (final (index, step)
                in strings.text('routerRegisterStepLabel').split('·').indexed)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: index == 0
                      ? theme.colorScheme.surfaceContainerHighest
                      : theme.colorScheme.surface,
                  border: Border.all(color: theme.colorScheme.outline),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  step.trim(),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: index == 0
                        ? context.ownerColors.accent
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Text(strings.text('location'), style: theme.textTheme.labelLarge),
        const SizedBox(height: 7),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            border: Border.all(color: theme.colorScheme.outline),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Text(widget.siteName, style: theme.textTheme.bodyMedium),
        ),
        const SizedBox(height: 18),
        Text(strings.text('routerLabel'), style: theme.textTheme.labelLarge),
        const SizedBox(height: 7),
        TextField(
          controller: _name,
          decoration: InputDecoration(hintText: strings.text('routerFour')),
        ),
        const SizedBox(height: 12),
        Text(strings.text('routerModel'), style: theme.textTheme.labelLarge),
        const SizedBox(height: 7),
        TextField(
          controller: _model,
          decoration: InputDecoration(
            hintText: strings.text('routerModelHint'),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          strings.text('serialNumberOptional'),
          style: theme.textTheme.labelLarge,
        ),
        const SizedBox(height: 7),
        TextField(
          controller: _serial,
          decoration: InputDecoration(hintText: strings.text('serialNumber')),
        ),
        const SizedBox(height: 16),
        NoticeCard(
          title: strings.text('privateConnection'),
          message: strings.text('registrationDoesNotConnect'),
          color: theme.colorScheme.onSurface,
          surface: theme.colorScheme.surface,
          borderColor: theme.colorScheme.outline,
          icon: null,
        ),
        const SizedBox(height: 18),
        PrimaryButton(
          label: strings.text('registerAndContinue'),
          cornerRadius: 12,
          enabled: !widget.isWorking,
          isLoading: widget.isWorking,
          onPressed: () => widget.onContinue(
            _name.text.trim(),
            _model.text.trim(),
            _serial.text.trim().isEmpty ? null : _serial.text.trim(),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            strings.text('noCredentialsShown'),
            style: theme.textTheme.labelSmall,
          ),
        ),
      ],
    );
  }
}

class _SetupStateContent extends StatelessWidget {
  const _SetupStateContent({
    required this.routerName,
    required this.siteName,
    required this.setupState,
    required this.isWorking,
    required this.verificationStatuses,
    required this.hasPendingVerification,
    required this.currentCheckStatus,
    required this.backLabelKey,
    required this.onContinue,
    required this.onReturn,
    required this.onInstaller,
    required this.onViewChecks,
    required this.onComplete,
  });

  final String routerName;
  final String siteName;
  final int setupState;
  final bool isWorking;
  final Map<String, String> verificationStatuses;
  final bool hasPendingVerification;
  final String? currentCheckStatus;
  final String backLabelKey;
  final VoidCallback onContinue;
  final VoidCallback onReturn;
  final VoidCallback onInstaller;
  final VoidCallback onViewChecks;
  final VoidCallback onComplete;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(switch (setupState) {
          5 => strings.text('routerConnectStepLabel', {
            'site': siteName,
            'router': routerName,
          }),
          6 => strings.text('routerGuestStepLabel', {
            'site': siteName,
            'router': routerName,
          }),
          4 => strings.text('routerReadyStepLabel', {
            'site': siteName,
            'router': routerName,
          }),
          3 => '$siteName · $routerName',
          _ => '$routerName · $siteName',
        }, style: theme.textTheme.bodySmall),
        const SizedBox(height: 18),
        if (setupState == 5) ...[
          NoticeCard(
            title: strings.text('privateSetupNeeded'),
            message: strings.text('privateSetupNeededHint'),
            color: context.ownerColors.warning,
            surface: context.ownerColors.warningSurface,
            showAccentBar: true,
          ),
          const SizedBox(height: 10),
          NoticeCard(
            title: strings.text('privateConnection'),
            message: strings.text('privateSetupNext'),
            color: theme.colorScheme.onSurface,
            surface: theme.colorScheme.surface,
            icon: null,
            borderColor: theme.colorScheme.outline,
          ),
        ] else if (setupState == 1)
          NoticeCard(
            title: strings.text('authorizedInstallerOnly'),
            message: strings.text('authorizedSetupHint'),
            color: theme.colorScheme.onSurface,
            surface: theme.colorScheme.surface,
            icon: null,
            borderColor: theme.colorScheme.outline,
          )
        else if (setupState == 6) ...[
          NoticeCard(
            title: strings.text('privateConnectionPassed'),
            message: strings.text('privateConnectionPassedHint'),
            color: context.ownerColors.success,
            surface: context.ownerColors.successSurface,
            showAccentBar: true,
          ),
          const SizedBox(height: 10),
          NoticeCard(
            title: strings.text('guestSignIn'),
            message: strings.text('guestTestNext'),
            color: theme.colorScheme.onSurface,
            surface: theme.colorScheme.surface,
            icon: null,
            borderColor: theme.colorScheme.outline,
          ),
        ] else if (setupState == 4) ...[
          NoticeCard(
            title: strings.text('routerAllChecksPassed'),
            message: strings.text('routerAllChecksPassedHint'),
            color: context.ownerColors.success,
            surface: context.ownerColors.successSurface,
            showAccentBar: true,
          ),
          const SizedBox(height: 10),
          NoticeCard(
            title: strings.text('whatNext'),
            message: strings.text('routerReadyNext'),
            color: theme.colorScheme.onSurface,
            surface: theme.colorScheme.surface,
            icon: null,
            borderColor: theme.colorScheme.outline,
          ),
        ] else if (setupState == 3 &&
            verificationStatuses['guest-sign-in'] == 'PASSED' &&
            verificationStatuses['accounting'] != 'PASSED') ...[
          NoticeCard(
            title: strings.text('guestsCanSignIn'),
            message: strings.text('guestSignInPassedHint'),
            color: context.ownerColors.success,
            surface: context.ownerColors.successSurface,
            showAccentBar: true,
          ),
          const SizedBox(height: 10),
          NoticeCard(
            title: strings.text('usageNotRecorded'),
            message: strings.text('usageNotRecordedHint'),
            color: context.ownerColors.warning,
            surface: context.ownerColors.warningSurface,
            showAccentBar: true,
          ),
        ] else ...[
          for (final check in const [
            'private-reachability',
            'guest-sign-in',
            'accounting',
          ])
            _CheckRow(
              status: verificationStatuses[check],
              title: switch (check) {
                'private-reachability' => strings.text('privateConnection'),
                'guest-sign-in' => strings.text('guestSignIn'),
                _ => strings.text('accountingCheck'),
              },
              state: switch (verificationStatuses[check]) {
                'PASSED' => strings.text('alreadyVerified'),
                'PENDING' => strings.text('waitingForTest'),
                'FAILED' => strings.text('routerCheckFailed'),
                'UNVERIFIED' => strings.text('routerCheckUnverified'),
                _ => strings.text('notCheckedYet'),
              },
            ),
        ],
        const Spacer(),
        PrimaryButton(
          label: switch (setupState) {
            1 => strings.text('continueAuthorizedSetup'),
            5 => strings.text('checkRouterConnection'),
            6 => strings.text(
              verificationStatuses['guest-sign-in'] == 'PASSED'
                  ? 'runUsageCheck'
                  : 'runGuestWifiTest',
            ),
            2 => strings.text('refreshCheckResults'),
            3 => strings.text(
              verificationStatuses['guest-sign-in'] == 'PASSED' &&
                      verificationStatuses['accounting'] != 'PASSED'
                  ? 'retryUsageCheck'
                  : hasPendingVerification
                  ? 'refreshCheckResults'
                  : currentCheckStatus == 'FAILED' ||
                        currentCheckStatus == 'UNVERIFIED'
                  ? 'retryRouterCheck'
                  : 'runNextRouterCheck',
            ),
            _ => strings.text('openRouterDashboard'),
          },
          cornerRadius: 12,
          onPressed: setupState == 4 || setupState == 7
              ? onComplete
              : onContinue,
          enabled: !isWorking,
          isLoading: isWorking,
        ),
        const SizedBox(height: 8),
        Center(
          child: TextButton(
            style: TextButton.styleFrom(
              foregroundColor: context.ownerColors.accent,
            ),
            onPressed: setupState == 5
                ? onInstaller
                : setupState == 4
                ? onViewChecks
                : onReturn,
            child: Text(
              strings.text(
                setupState == 5
                    ? 'openInstallerInstructions'
                    : setupState == 6
                    ? 'returnToConnectionCheck'
                    : setupState == 2
                    ? 'returnToSetup'
                    : setupState == 3
                    ? 'backToRouterSetup'
                    : setupState == 4
                    ? 'viewSetupChecks'
                    : setupState == 7
                    ? 'backToReady'
                    : backLabelKey,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({
    required this.status,
    required this.title,
    required this.state,
  });

  final String? status;
  final String title;
  final String state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.ownerColors;
    final color = switch (status) {
      'PASSED' => colors.success,
      'PENDING' || 'UNVERIFIED' => colors.warning,
      'FAILED' => colors.danger,
      _ => theme.colorScheme.onSurface,
    };
    final surface = switch (status) {
      'PASSED' => colors.successSurface,
      'PENDING' || 'UNVERIFIED' => colors.warningSurface,
      'FAILED' => colors.dangerSurface,
      _ => theme.colorScheme.surface,
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: surface,
        border: status == null
            ? Border.all(color: theme.colorScheme.outline)
            : null,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 3,
            height: 38,
            decoration: BoxDecoration(
              color: status == null ? theme.colorScheme.outline : color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.labelLarge?.copyWith(color: color),
                ),
                const SizedBox(height: 2),
                Text(state, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
