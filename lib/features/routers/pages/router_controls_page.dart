import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_controller.dart';
import '../../../app/app_strings.dart';
import '../../../app/washaspot_theme.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/owner_bottom_navigation.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/secondary_text_button.dart';
import 'router_action_history_page.dart';
import 'router_detail_page.dart';

enum _ControlAction { pause, reboot, shutdown }

Widget _sitesNavigation(BuildContext context) => OwnerBottomNavigation(
  selectedIndex: 1,
  hasAccess: context.watch<AppController>().hasSubscriptionAccess,
  onDestinationSelected: (index) {
    final app = context.read<AppController>();
    Navigator.of(context).popUntil((route) => route.isFirst);
    app.requestTab(index);
  },
);

class RouterControlsPage extends StatelessWidget {
  const RouterControlsPage({super.key, required this.router});

  final RouterSummary router;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final routerTitle = router.name.replaceFirst(
      'Router',
      strings.text('router'),
    );
    return Scaffold(
      appBar: OwnerAppBar(
        title: strings.text('routerControls'),
        showDivider: true,
      ),
      bottomNavigationBar: _sitesNavigation(context),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 5, 18, 18),
                children: [
                  Text(
                    '$routerTitle · ${router.site}',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Column(
                      children: [
                        _ActionRow(
                          title: strings.text('pauseWifi'),
                          detail: strings.text('pauseWifiDetail'),
                          onTap: () =>
                              _openAction(context, _ControlAction.pause),
                        ),
                        const Divider(height: 1, indent: 16, endIndent: 16),
                        _ActionRow(
                          title: strings.text('rebootRouter'),
                          detail: strings.text('rebootRouterDetail'),
                          onTap: () =>
                              _openAction(context, _ControlAction.reboot),
                        ),
                        const Divider(height: 1, indent: 16, endIndent: 16),
                        _ActionRow(
                          title: strings.text('shutdownRouter'),
                          detail: strings.text('stagingOnly'),
                          onTap: () =>
                              _openAction(context, _ControlAction.shutdown),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
              child: Column(
                children: [
                  PrimaryButton(
                    label: strings.text('reviewPause'),
                    onPressed: () => _openAction(context, _ControlAction.pause),
                  ),
                  const SizedBox(height: 5),
                  SecondaryTextButton(
                    label: strings.text('reviewRebootOrShutdown'),
                    onPressed: () => _chooseRebootOrShutdown(context, strings),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openAction(BuildContext context, _ControlAction action) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(),
      builder: (_) => _RouterActionSheet(router: router, action: action),
    );
  }

  void _chooseRebootOrShutdown(BuildContext context, AppStrings strings) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(strings.text('rebootRouter')),
                subtitle: Text(strings.text('rebootRouterDetail')),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _openAction(context, _ControlAction.reboot);
                },
              ),
              ListTile(
                title: Text(strings.text('shutdownRouter')),
                subtitle: Text(strings.text('stagingOnly')),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _openAction(context, _ControlAction.shutdown);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.title,
    required this.detail,
    required this.onTap,
  });

  final String title;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    title: Text(title),
    subtitle: Text(detail),
    trailing: const Icon(Icons.chevron_right_rounded),
    onTap: onTap,
  );
}

class _RouterActionSheet extends StatefulWidget {
  const _RouterActionSheet({required this.router, required this.action});

  final RouterSummary router;
  final _ControlAction action;

  @override
  State<_RouterActionSheet> createState() => _RouterActionSheetState();
}

class _RouterActionSheetState extends State<_RouterActionSheet> {
  int _state = 0;
  bool _routerMissing = false;
  bool _isWorking = false;
  RouterActionImpactPreview? _impactPreview;
  RouterActionSnapshot? _apiAction;
  String? _apiRequestId;
  String? _actionKey;
  String? _errorMessage;

  bool get _isPause => widget.action == _ControlAction.pause;
  bool get _isReboot => widget.action == _ControlAction.reboot;
  bool get _isApiAction =>
      widget.router.routerId != null &&
      context.read<AuthRepository>() is! FixtureOwnerRepository;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _isApiAction && widget.action != _ControlAction.shutdown) {
        _advanceApi(AppStrings.read(context));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final headline = _headline(strings);
    final buttonText = _buttonText(strings);
    final secondaryText = _secondaryText(strings);
    return PopScope(
      canPop: !_isWorking,
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height,
        child: Scaffold(
          appBar: OwnerAppBar(
            title: headline,
            showDivider: true,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: _isWorking ? null : () => Navigator.of(context).pop(),
            ),
          ),
          bottomNavigationBar: _sitesNavigation(context),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_subtitle(strings), style: theme.textTheme.bodySmall),
                  if (_routerMissing) ...[
                    const SizedBox(height: 10),
                    NoticeCard(
                      title: strings.text('routerActionErrorTitle'),
                      message:
                          _errorMessage ??
                          strings.text('routerIntegrationUnavailable'),
                      color: context.ownerColors.warning,
                      surface: context.ownerColors.warningSurface,
                      icon: Icons.info_outline_rounded,
                    ),
                  ],
                  const SizedBox(height: 8),
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.zero,
                      children: [
                        const SizedBox(height: 8),
                        if (_impactPreview != null && _apiAction == null)
                          NoticeCard(
                            title: strings.text('impactPreview'),
                            message: _impactPreview!.impactCountVerified
                                ? '${strings.text('affectedSessions')}: ${_impactPreview!.affectedActiveSessions}. ${_impactPreview!.warnings.join(' ')}'
                                : '${strings.text('impactCountUnverified')} ${_impactPreview!.warnings.join(' ')}',
                            color: context.ownerColors.warning,
                            surface: context.ownerColors.warningSurface,
                          ),
                        if (_apiAction != null &&
                            _apiAction!.status != 'UNVERIFIED' &&
                            _apiAction!.status != 'FAILED')
                          NoticeCard(
                            title: strings.text(
                              _apiAction!.status == 'CONFIRMED'
                                  ? _isPause
                                        ? 'pauseConfirmed'
                                        : 'routerActionConfirmed'
                                  : 'awaitingVerification',
                            ),
                            message: _apiAction!.safeSummary.isEmpty
                                ? strings.text('doNotRepeatRequest')
                                : _apiAction!.safeSummary,
                            color: _apiAction!.status == 'CONFIRMED'
                                ? context.ownerColors.success
                                : context.ownerColors.warning,
                            surface: _apiAction!.status == 'CONFIRMED'
                                ? context.ownerColors.successSurface
                                : context.ownerColors.warningSurface,
                          ),
                        if (_apiAction != null &&
                            (_apiAction!.status == 'UNVERIFIED' ||
                                _apiAction!.status == 'FAILED')) ...[
                          _warningCard(
                            strings.text('changeNotConfirmed'),
                            strings.text('dontSendAgainUnknownOutcome'),
                          ),
                          const SizedBox(height: 10),
                          _neutralCard(
                            strings.text('whatToDoNext'),
                            strings.text('checkSameRequestOnSite'),
                          ),
                        ],
                        if (!_isApiAction || _apiAction == null)
                          ..._stateContent(strings, theme),
                      ],
                    ),
                  ),
                  if (widget.action == _ControlAction.shutdown &&
                      (_isApiAction || _state <= 1))
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: theme.colorScheme.error,
                          foregroundColor: theme.colorScheme.onError,
                        ),
                        onPressed: _isWorking ? null : () => _advance(strings),
                        child: Text(buttonText),
                      ),
                    )
                  else
                    PrimaryButton(
                      label: _isWorking ? strings.text('loading') : buttonText,
                      onPressed: _isWorking ? null : () => _advance(strings),
                    ),
                  const SizedBox(height: 5),
                  SecondaryTextButton(
                    label: secondaryText,
                    onPressed: _isWorking ? null : _secondaryAction,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _headline(AppStrings strings) {
    if (_isApiAction) {
      if (_apiAction?.status == 'CONFIRMED') {
        return strings.text(
          _isPause ? 'guestWifiPaused' : 'routerActionConfirmed',
        );
      }
      if (_apiAction != null) {
        return strings.text(
          _apiAction!.status == 'FAILED' || _apiAction!.status == 'UNVERIFIED'
              ? 'actionNotConfirmed'
              : _isPause
              ? 'pauseRequested'
              : 'rebootRequested',
        );
      }
      if (_apiRequestId != null) {
        return strings.text(_isPause ? 'pauseRequested' : 'rebootRequested');
      }
      return strings.text(_isPause ? 'pauseWifiQuestion' : 'rebootQuestion');
    }
    if (_isPause) {
      return switch (_state) {
        0 => strings.text('pauseWifiQuestion'),
        1 => strings.text('pauseRequested'),
        2 => strings.text('guestWifiPaused'),
        3 => strings.text('resumeGuestWifiQuestion'),
        _ => strings.text('resumeRequested'),
      };
    }
    if (_isReboot) {
      return switch (_state) {
        0 => strings.text('rebootQuestion'),
        1 => strings.text('rebootRequested'),
        _ => strings.text('routerBackOnline'),
      };
    }
    return switch (_state) {
      0 => strings.text('shutdownQuestion'),
      1 => strings.text('verifyShutdownAccess'),
      2 => strings.text('shutdownRequested'),
      _ => strings.text('actionNotConfirmed'),
    };
  }

  String _subtitle(AppStrings strings) {
    if (_isApiAction) {
      final requestId = _apiAction?.requestId;
      return requestId == null
          ? '${widget.router.name} · ${widget.router.site}'
          : '${widget.router.name} · ${strings.text('requestIdLabel')}: $requestId';
    }
    if (_isPause && _state == 1) {
      return strings.text('requestDemo042');
    }
    if (_isPause && _state == 2) {
      return strings.text('verifiedAndReachable');
    }
    if (_isPause && _state == 4) {
      return strings.text('requestDemo045');
    }
    if (_isReboot && _state > 0) {
      return strings.text('requestDemo043');
    }
    if (widget.action == _ControlAction.shutdown && _state <= 1) {
      return strings.text('routerOneStagingOnly');
    }
    if (widget.action == _ControlAction.shutdown && _state == 2) {
      return strings.text('shutdownDemo044');
    }
    if (widget.action == _ControlAction.shutdown && _state == 3) {
      return strings.text('requestDemo044');
    }
    return '${widget.router.name} · ${widget.router.site}';
  }

  String _buttonText(AppStrings strings) {
    if (_isApiAction) {
      if (_apiRequestId != null && _apiAction == null) {
        return strings.text('checkStatus');
      }
      if (_apiAction == null) {
        if (_impactPreview == null) return strings.text('reviewRouterImpact');
        return strings.text(_isPause ? 'confirmPause' : 'authorizeReboot');
      }
      if (_apiAction!.status == 'CONFIRMED') {
        return strings.text('returnToRouter');
      }
      return strings.text('checkStatus');
    }
    if (_isPause) {
      return switch (_state) {
        0 => strings.text('confirmPause'),
        1 => strings.text('checkStatus'),
        2 => strings.text('reviewResume'),
        3 => strings.text('confirmResume'),
        _ => strings.text('checkStatus'),
      };
    }
    if (_isReboot) {
      return switch (_state) {
        0 => strings.text('authorizeReboot'),
        1 => strings.text('checkStatus'),
        _ => strings.text('openRouterDetails'),
      };
    }
    return switch (_state) {
      0 => strings.text('verifyIdentityAndAuthorize'),
      1 => strings.text('verifyAndReviewRequest'),
      _ => strings.text('checkStatusOnly'),
    };
  }

  String _secondaryText(AppStrings strings) {
    if (_isApiAction && _apiAction != null) {
      return strings.text(switch (_apiAction!.status) {
        'UNVERIFIED' || 'FAILED' => 'viewActionHistory',
        'CONFIRMED' => 'viewChangeHistory',
        _ => 'returnToRouter',
      });
    }
    if (_isPause) {
      return switch (_state) {
        0 => strings.text('keepWifiOn'),
        2 => strings.text('viewChangeHistory'),
        3 => strings.text('keepWifiPaused'),
        _ => strings.text('returnToRouter'),
      };
    }
    if (_isReboot) {
      return _state == 0
          ? strings.text('cancel')
          : _state == 2
          ? strings.text('viewActionHistory')
          : strings.text('returnToRouter');
    }
    return _state == 0 || _state == 1
        ? strings.text('cancelShutdown')
        : _state == 2
        ? strings.text('openActionHistory')
        : strings.text('viewActionHistory');
  }

  List<Widget> _stateContent(AppStrings strings, ThemeData theme) {
    if (_isPause) {
      return _pauseContent(strings, theme);
    }
    if (_isReboot) {
      return _rebootContent(strings, theme);
    }
    return _shutdownContent(strings, theme);
  }

  List<Widget> _pauseContent(AppStrings strings, ThemeData theme) {
    return switch (_state) {
      0 => [
        _warningCard(
          strings.text('newGuestsCannotSignIn'),
          strings.text('manageRouterWhilePaused'),
        ),
        if (!_isApiAction) ...[
          const SizedBox(height: 10),
          _neutralCard(
            strings.text('peopleAlreadyConnected', {'count': 32}),
            strings.text('connectedUntilPassesExpire'),
          ),
          const SizedBox(height: 10),
          Text(strings.text('reason'), style: theme.textTheme.labelLarge),
          const SizedBox(height: 5),
          Card(
            child: ListTile(title: Text(strings.text('scheduledMaintenance'))),
          ),
        ],
      ],
      1 => [
        _warningCard(
          strings.text('awaitingVerification'),
          strings.text('hidePauseUntilConfirmed'),
        ),
        const SizedBox(height: 10),
        _neutralCard(
          strings.text('requestedJustNow'),
          strings.text('doNotRepeatRequest'),
        ),
      ],
      2 => [
        _successCard(
          strings.text('pauseConfirmed'),
          strings.text('newGuestSignInsBlocked'),
        ),
        const SizedBox(height: 10),
        Card(
          child: ListTile(
            title: Text(strings.text('resumeGuestWifi')),
            subtitle: Text(
              strings.text('passesCanReconnectWhenServiceRestored'),
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
          ),
        ),
      ],
      3 => [
        _successCard(
          strings.text('routerReachable'),
          strings.text('newSignInsEnabledAfterConfirmation'),
        ),
        const SizedBox(height: 10),
        _neutralCard(
          strings.text('originalExpiryApplies'),
          strings.text('unexpiredPassesHint'),
        ),
      ],
      _ => [
        _warningCard(
          strings.text('awaitingVerification'),
          strings.text('hideResumeUntilConfirmed'),
        ),
      ],
    };
  }

  List<Widget> _rebootContent(AppStrings strings, ThemeData theme) {
    return switch (_state) {
      0 => [
        _warningCard(
          strings.text('temporaryOutage'),
          strings.text('rebootImpactMessage'),
        ),
        const SizedBox(height: 10),
        Text(strings.text('reason'), style: theme.textTheme.labelLarge),
        const SizedBox(height: 5),
        Card(
          child: ListTile(title: Text(strings.text('restoreNetworkService'))),
        ),
      ],
      1 => [
        _warningCard(
          strings.text('awaitingDeviceReturn'),
          strings.text('routerStatusNotYetVerified'),
        ),
      ],
      _ => [
        _successCard(
          strings.text('recoveryVerified'),
          strings.text('deviceReturnedAndPassedHealthCheck'),
        ),
      ],
    };
  }

  List<Widget> _shutdownContent(AppStrings strings, ThemeData theme) {
    return switch (_state) {
      0 => [
        _warningCard(
          strings.text('serviceWillStop'),
          strings.text('shutdownRecoveryHint'),
        ),
        const SizedBox(height: 10),
        Text(strings.text('reason'), style: theme.textTheme.labelLarge),
        const SizedBox(height: 5),
        Card(child: ListTile(title: Text(strings.text('onSiteMaintenance')))),
        const SizedBox(height: 10),
        Text(
          strings.text('recoveryContact'),
          style: theme.textTheme.labelLarge,
        ),
        const SizedBox(height: 5),
        Card(
          child: ListTile(title: Text(strings.text('siteTechnicianAvailable'))),
        ),
      ],
      1 => [
        _warningCard(
          strings.text('highImpactAction'),
          strings.text('shutdownRequiresAuthorization'),
        ),
        const SizedBox(height: 12),
        Text(
          strings.text('verificationCode'),
          style: theme.textTheme.labelLarge,
        ),
        const SizedBox(height: 5),
        TextField(
          decoration: InputDecoration(hintText: strings.text('enterCode')),
        ),
      ],
      2 => [
        _warningCard(
          strings.text('outcomeNotYetVerified'),
          strings.text('shutdownUnverifiedHint'),
        ),
      ],
      _ => [
        _warningCard(
          strings.text('changeNotConfirmed'),
          strings.text('dontSendAgainUnknownOutcome'),
        ),
        const SizedBox(height: 10),
        _neutralCard(
          strings.text('whatToDoNext'),
          strings.text('checkSameRequestOnSite'),
        ),
      ],
    };
  }

  NoticeCard _warningCard(String title, String message) => NoticeCard(
    title: title,
    message: message,
    color: context.ownerColors.warning,
    surface: context.ownerColors.warningSurface,
    icon: null,
    showAccentBar: true,
  );

  NoticeCard _successCard(String title, String message) => NoticeCard(
    title: title,
    message: message,
    color: context.ownerColors.success,
    surface: context.ownerColors.successSurface,
    icon: null,
    showAccentBar: true,
  );

  NoticeCard _neutralCard(String title, String message) => NoticeCard(
    title: title,
    message: message,
    color: Theme.of(context).colorScheme.onSurface,
    surface: Theme.of(context).colorScheme.surface,
    icon: null,
    borderColor: Theme.of(context).colorScheme.outline,
  );

  void _advance(AppStrings strings) {
    if (_isApiAction) {
      if (_apiAction?.status == 'CONFIRMED') {
        Navigator.of(context).pop();
        return;
      }
      _advanceApi(strings);
      return;
    }
    if (widget.router.routerId == null || widget.router.routerId!.isEmpty) {
      setState(() => _routerMissing = true);
      return;
    }
    if (_isPause && _state < 4) {
      setState(() => _state += 1);
      return;
    }
    if (_isReboot && _state == 0) {
      setState(() => _state = 1);
      return;
    }
    if (_isReboot && _state == 1) {
      setState(() => _state = 2);
      return;
    }
    if (_isReboot && _state == 2) {
      Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => RouterDetailPage(router: widget.router),
        ),
      );
      return;
    }
    if (widget.action == _ControlAction.shutdown && _state < 3) {
      setState(() => _state += 1);
    }
  }

  Future<void> _advanceApi(AppStrings strings) async {
    if (widget.action == _ControlAction.shutdown) {
      setState(() => _routerMissing = true);
      return;
    }
    final routerId = widget.router.routerId;
    if (routerId == null) return;
    setState(() {
      _isWorking = true;
      _routerMissing = false;
      _errorMessage = null;
    });
    try {
      final repository = context.read<RouterActionRepository>();
      if (_impactPreview == null) {
        final impact = await repository.fetchRouterActionImpact(
          routerId: routerId,
          action: _isPause ? 'PAUSE_GUEST_WIFI' : 'REBOOT',
        );
        if (impact.previewId.isEmpty ||
            impact.action != (_isPause ? 'PAUSE_GUEST_WIFI' : 'REBOOT')) {
          throw const OwnerRepositoryException('invalidApiResponse');
        }
        if (mounted) {
          setState(() {
            _impactPreview = impact;
          });
        }
      } else if (_apiRequestId == null) {
        _actionKey ??= 'router-action-${DateTime.now().microsecondsSinceEpoch}';
        final result = await repository.requestRouterAction(
          routerId: routerId,
          action: _impactPreview!.action,
          impactPreviewId: _impactPreview!.previewId,
          idempotencyKey: _actionKey!,
        );
        if (result.requestId.isEmpty) {
          throw const OwnerRepositoryException('invalidApiResponse');
        }
        if (mounted) {
          setState(() {
            _apiAction = result;
            _apiRequestId = result.requestId;
            _state = 2;
          });
        }
      } else {
        final result = await repository.fetchRouterActionStatus(
          routerId: routerId,
          requestId: _apiRequestId!,
        );
        if (mounted) setState(() => _apiAction = result);
      }
    } on OwnerRepositoryException catch (error) {
      if (mounted) {
        setState(() {
          _routerMissing = true;
          if (error.apiCode == 'IMPACT_PREVIEW_STALE') {
            _impactPreview = null;
            _actionKey = null;
            _errorMessage = strings.text('impactPreviewExpired');
          } else {
            _errorMessage = strings.text(error.messageKey);
          }
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _routerMissing = true;
          _errorMessage = strings.text('apiRequestFailed');
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isWorking = false);
      }
    }
  }

  void _secondaryAction() {
    final navigator = Navigator.of(context);
    if (_isApiAction) {
      final status = _apiAction?.status;
      if (status == 'UNVERIFIED' ||
          status == 'FAILED' ||
          status == 'CONFIRMED') {
        navigator.push<void>(
          MaterialPageRoute<void>(
            builder: (_) => RouterActionHistoryPage(
              router: widget.router,
              backToRouterDepth: 3,
            ),
          ),
        );
      } else {
        navigator.pop();
      }
      return;
    }
    final shouldOpenHistory =
        (_isPause && _state == 2) ||
        (_isReboot && _state == 2) ||
        (widget.action == _ControlAction.shutdown && _state >= 2);
    if (shouldOpenHistory) {
      navigator.push<void>(
        MaterialPageRoute<void>(
          builder: (_) => RouterActionHistoryPage(
            router: widget.router,
            backToRouterDepth: 3,
          ),
        ),
      );
      return;
    }
    navigator.pop();
  }
}
