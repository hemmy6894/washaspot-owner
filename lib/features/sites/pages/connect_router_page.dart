import '../location_layout.dart';
import '../../plans/pages/wifi_plans_page.dart';
import '../../routers/widgets/router_connection_sheet.dart';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../core/data/owner_repositories.dart';
import '../../routers/pages/router_detail_page.dart';
import '../../routers/widgets/router_onboarding_sheet.dart';
import '../../../shared/widgets/owner_app_bar.dart';

class ConnectRouterPage extends StatefulWidget {
  const ConnectRouterPage({
    super.key,
    required this.siteName,
    this.siteId,
    this.existingRouterId,
    this.existingRouterName,
    this.reviewChecks = false,
    this.guestWifiName,
  });

  final String siteName;
  final String? siteId;
  final String? existingRouterId;
  final String? existingRouterName;
  final bool reviewChecks;
  final String? guestWifiName;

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
        final pending = checks.where(
          (check) =>
              check.status == 'PENDING' &&
              check.verificationId.isNotEmpty &&
              _checkKind(check.kind) != null,
        );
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
        } else if (_verificationStatuses.isNotEmpty || widget.reviewChecks) {
          // Guest installation starts a new connection version. Its checks
          // can be empty even though the router is already paired.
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
      if (result.verificationId.isEmpty ||
          (_verificationId != null &&
              result.verificationId != _verificationId) ||
          (result.kind != null && _checkKind(result.kind) != check)) {
        throw const OwnerRepositoryException('invalidApiResponse');
      }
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
          builder: (_) =>
              RouterOnboardingSheet(routerId: routerId, caption: _caption),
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
    if (_verificationId != null) {
      await _verifyOrRefresh();
      return;
    }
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

  final _name = TextEditingController(),
      _model = TextEditingController(),
      _serial = TextEditingController();
  @override
  void dispose() {
    _name.dispose();
    _model.dispose();
    _serial.dispose();
    super.dispose();
  }

  String get _caption =>
      [widget.siteName, ?_routerName].where((s) => s.isNotEmpty).join('  ·  ');
  Future<void> _manual() async {
    final id = _routerId;
    if (id == null || _isWorking) return;
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => RouterConnectionSheet(routerId: id, caption: _caption),
      ),
    );
    if (!mounted || saved != true) return;
    setState(() {
      _connectionConfirmed = false;
      _verificationStatuses.clear();
      _verificationStep = 0;
      _verificationId = null;
      _verificationAttempt++;
      _errorMessage = null;
      _setupState = 5;
    });
  }

  void _complete() {
    if (_routerId == null) return;
    if (widget.existingRouterId != null) {
      _exitSetup(result: true);
      return;
    }
    setState(() => _allowExit = true);
    Navigator.of(context).pushReplacement<void, void>(
      MaterialPageRoute(
        builder: (_) => RouterDetailPage(
          router: RouterSummary(
            name: _routerName ?? 'Router',
            site: widget.siteName,
            minutesSinceReport: 0,
            routerId: _routerId,
            siteId: widget.siteId,
          ),
        ),
      ),
    );
  }

  void _back() {
    if (_isWorking) return;
    if (_setupState == 0) {
      Navigator.maybePop(context);
    } else {
      _backWithinSetup();
    }
  }

  void _installer() => setState(() {
    _errorMessage = null;
    _setupState = 1;
  });
  @override
  Widget build(BuildContext context) {
    final u = LocationLayout(context);
    final t = AppStrings.of(context).text;
    final register = _setupState == 0,
        installer = _setupState == 1,
        connect = _setupState == 5,
        ready = _setupState == 4,
        review = _setupState == 7;
    final nextKind = const [
      'private-reachability',
      'guest-sign-in',
      'accounting',
    ][_verificationStep];
    final failed =
            _setupState == 3 && _verificationStatuses.containsKey(nextKind),
        waiting = _verificationId != null;
    final title = switch (_setupState) {
      0 => u.l('Add router', 'Ongeza ruta'),
      1 => u.l('Installer setup', 'Usanidi wa fundi'),
      5 => u.l('Connect router', 'Unganisha ruta'),
      3 || 7 => u.l('Check results', 'Matokeo ya ukaguzi'),
      4 => u.l('Router ready', 'Ruta iko tayari'),
      _ => u.l('Verify setup', 'Kagua usanidi'),
    };
    final usage =
        _verificationStatuses['guest-sign-in'] == 'PASSED' &&
        _verificationStep == 2;
    final wifi = widget.guestWifiName ?? u.l('guest Wi-Fi', 'Wi-Fi ya wageni');
    final rows = {
      'private-reachability': u.private,
      'guest-sign-in': u.l('Guest sign-in', 'Wageni kuingia'),
      'accounting': u.l('Usage recording', 'Kurekodi matumizi'),
    };
    Widget row(String key) {
      final state = _verificationStatuses[key];
      final ok = state == 'PASSED', pending = state == 'PENDING';
      return u.item(
        ok
            ? Icons.check_rounded
            : pending
            ? Icons.sync_rounded
            : state == null
            ? Icons.schedule_rounded
            : Icons.priority_high_rounded,
        rows[key]!,
        ok
            ? u.verified
            : pending
            ? u.l('Checking…', 'Inakaguliwa…')
            : state == null
            ? u.later
            : u.l('Not verified', 'Haijathibitishwa'),
        arrow: false,
        level: ok ? 0 : 1,
      );
    }

    return PopScope(
      canPop: (_setupState == 0 && !_isWorking) || _allowExit,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && !_isWorking) _backWithinSetup();
      },
      child: u.page(
        title,
        [
          if (_errorMessage != null) ...[
            u.txt(_errorMessage!, 15, u.v.danger),
            u.gap(14),
          ],
          if (installer) ...[
            u.contextRow(_caption),
            u.gap(21),
            u.tap(
              u.info(
                Icons.auto_awesome_outlined,
                u.l('Automatic setup', 'Usanidi otomatiki'),
                u.l(
                  'Copy one command into WebFig.',
                  'Nakili amri moja kwenye WebFig.',
                ),
                link: true,
              ),
              _isWorking ? null : _continueAuthorizedSetup,
            ),
            u.gap(13),
            u.tap(
              u.info(
                Icons.tune_rounded,
                u.l('Manual connection', 'Unganisha mwenyewe'),
                u.l(
                  'Enter the private connection details.',
                  'Weka taarifa za muunganisho binafsi.',
                ),
                link: true,
              ),
              _isWorking ? null : _manual,
            ),
            u.gap(18),
            u.note(
              Icons.shield_outlined,
              u.l(
                'Only share setup access with your installer.',
                'Ruhusu fundi wako pekee kufanya usanidi.',
              ),
            ),
            if (_isWorking) const LinearProgressIndicator(),
          ] else ...[
            u.progress(
              register
                  ? 1
                  : connect
                  ? 2
                  : ready
                  ? 4
                  : 3,
              _caption,
            ),
            if (register) ...[
              u.field(
                u.l('Router name', 'Jina la ruta'),
                _name,
                icon: Icons.router_outlined,
                enabled: !_isWorking,
                limit: 120,
              ),
              u.field(
                u.l('Model', 'Aina'),
                _model,
                enabled: !_isWorking,
                limit: 120,
              ),
              u.field(
                u.l('Serial number', 'Namba ya kifaa'),
                _serial,
                enabled: !_isWorking,
                limit: 120,
              ),
              u.note(
                Icons.info_outline_rounded,
                u.l(
                  'Find the serial number on the router label.',
                  'Namba ya kifaa ipo kwenye lebo ya ruta.',
                ),
              ),
            ] else if (connect) ...[
              u.banner(
                Icons.lock_outline_rounded,
                u.private,
                u.l(
                  'Connect once to manage this router securely.',
                  'Unganisha mara moja ili usimamie ruta kwa usalama.',
                ),
              ),
              u.gap(20),
              u.tap(
                u.info(
                  Icons.handyman_outlined,
                  u.l('Installer setup', 'Usanidi wa fundi'),
                  u.l(
                    'Open WebFig from the router’s local network.',
                    'Fungua WebFig kwenye mtandao wa ruta.',
                  ),
                  link: true,
                ),
                _isWorking ? null : _installer,
              ),
            ] else ...[
              if (ready) ...[
                u.banner(
                  Icons.check_circle_outline_rounded,
                  u.l('All checks passed', 'Ukaguzi umekamilika'),
                  u.l(
                    'Guests can sign in and usage is recorded.',
                    'Wageni wanaweza kuingia na matumizi yanarekodiwa.',
                  ),
                ),
                u.gap(17),
              ],
              u.group([for (final key in rows.keys) row(key)]),
              u.gap(20),
              if (ready && widget.siteId != null)
                u.tap(
                  u.info(
                    Icons.confirmation_number_outlined,
                    u.l('Wi-Fi plans', 'Vifurushi vya Wi-Fi'),
                    u.l(
                      'Create a pass for ${widget.siteName}.',
                      'Unda kifurushi cha ${widget.siteName}.',
                    ),
                    link: true,
                  ),
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => Scaffold(
                        appBar: OwnerAppBar(title: widget.siteName),
                        body: WiFiPlansPage(siteId: widget.siteId),
                      ),
                    ),
                  ),
                )
              else if (!ready && !review)
                u.note(
                  Icons.phone_iphone_rounded,
                  failed && _verificationStep == 0
                      ? t('routerPeerNeedsVerification')
                      : failed
                      ? u.l(
                          'Browse on guest Wi-Fi for one minute, then retry.',
                          'Tumia Wi-Fi ya wageni kwa dakika moja, kisha ujaribu tena.',
                        )
                      : u.l(
                          'Use the free setup pass on $wifi.',
                          'Tumia vocha ya majaribio kwenye $wifi.',
                        ),
                ),
            ],
          ],
        ],
        onBack: _back,
        actions: [
          if (register)
            u.primary(
              u.l('Register and continue', 'Sajili na uendelee'),
              arrow: true,
              loading: _isWorking,
              onPressed: () => _register(
                _name.text.trim(),
                _model.text.trim(),
                _serial.text.trim(),
              ),
            )
          else if (connect) ...[
            u.primary(
              u.l('Check connection', 'Kagua muunganisho'),
              ic: Icons.refresh_rounded,
              loading: _isWorking,
              onPressed: _checkPrivateConnection,
            ),
            u.secondary(
              u.l('Open installer setup', 'Fungua usanidi wa fundi'),
              onPressed: _isWorking ? null : _installer,
            ),
          ] else if (!installer) ...[
            u.primary(
              ready || review
                  ? u.l('Open router', 'Fungua ruta')
                  : waiting
                  ? u.check
                  : failed
                  ? usage
                        ? u.l('Retry usage check', 'Kagua matumizi tena')
                        : u.l('Retry check', 'Kagua tena')
                  : u.l('Run next check', 'Endelea kukagua'),
              ic: ready || review
                  ? Icons.router_outlined
                  : Icons.refresh_rounded,
              loading: _isWorking,
              onPressed: ready || review
                  ? _complete
                  : _setupState == 3 && _verificationStatuses.isEmpty
                  ? _checkPrivateConnection
                  : _verifyOrRefresh,
            ),
            u.secondary(
              ready
                  ? u.l('View checks', 'Angalia ukaguzi')
                  : widget.existingRouterId != null
                  ? u.routerDetail
                  : u.l('Back to location', 'Rudi kwenye eneo'),
              onPressed: _isWorking
                  ? null
                  : ready
                  ? () => setState(() => _setupState = 7)
                  : () => _exitSetup(
                      result: widget.existingRouterId == null ? null : false,
                    ),
            ),
          ],
        ],
      ),
    );
  }

  void _backWithinSetup() {
    if (_setupState == 7) {
      setState(() => _setupState = 4);
    } else if (widget.reviewChecks && _setupState == 3) {
      _exitSetup(result: false);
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
