import '../../sites/location_layout.dart';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../core/data/owner_repositories.dart';
import 'router_action_history_page.dart';

class RouterControlsPage extends StatelessWidget {
  const RouterControlsPage({super.key, required this.router});
  final RouterSummary router;
  @override
  Widget build(BuildContext context) {
    final u = LocationLayout(context);
    Future<void> open(String action) async {
      final sent = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => RouterActionReview(router: router, action: action),
        ),
      );
      if (sent == true && context.mounted) Navigator.maybePop(context);
    }

    return u.page(
      u.controls,
      [
        u.contextRow('${router.site}  ·  ${router.name}'),
        u.gap(18),
        u.group([
          u.item(
            Icons.pause_rounded,
            u.l('Pause guest Wi-Fi', 'Sitisha Wi-Fi'),
            u.l('Stop new guest sign-ins.', 'Zuia wageni wapya kuingia.'),
            onTap: () => open('PAUSE_GUEST_WIFI'),
          ),
          u.item(
            Icons.restart_alt_rounded,
            u.l('Restart router', 'Anzisha ruta upya'),
            u.l('Disconnects guests briefly.', 'Wateja watakatika kwa muda.'),
            onTap: () => open('REBOOT'),
          ),
          u.item(
            Icons.power_settings_new_rounded,
            u.l('Shut down', 'Zima ruta'),
            u.l('Test environment only', 'Majaribio pekee'),
            red: true,
            onTap: () => open('SHUTDOWN'),
          ),
        ]),
        u.gap(25),
        u.h(u.l('Activity', 'Shughuli')),
        u.gap(11),
        u.group([
          u.item(
            Icons.history,
            u.history,
            u.l('Requests and results', 'Maombi na matokeo'),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => RouterActionHistoryPage(
                  router: router,
                  backToRouterDepth: 2,
                ),
              ),
            ),
          ),
        ]),
      ],
      actions: [
        u.secondary(
          u.routerDetail,
          onPressed: () => Navigator.maybePop(context),
        ),
      ],
    );
  }
}

class RouterActionReview extends StatefulWidget {
  const RouterActionReview({
    super.key,
    required this.router,
    required this.action,
  });
  final RouterSummary router;
  final String action;
  @override
  State<RouterActionReview> createState() => _ReviewState();
}

class _ReviewState extends State<RouterActionReview> {
  bool _isWorking = false;
  bool _identity = false;
  final _code = TextEditingController();
  bool get _demoShutdown =>
      widget.action == 'SHUTDOWN' &&
      widget.router.routerId?.startsWith('fixture-') == true &&
      context.read<RouterActionRepository>() is FixtureOwnerRepository;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _previewShutdown() {
    if (!_demoShutdown) return;
    if (!_identity) {
      setState(() => _identity = true);
      return;
    }
    _code.clear();
    setState(
      () => _apiAction = RouterActionSnapshot(
        requestId: 'DEMO-ACT-044',
        action: 'SHUTDOWN',
        status: _apiAction == null ? 'REQUESTED' : 'UNVERIFIED',
        safeSummary: 'Test environment only',
      ),
    );
  }

  RouterActionImpactPreview? _impactPreview;
  RouterActionSnapshot? _apiAction;
  String? _apiRequestId, _actionKey, _errorMessage, _blocked;

  String _reason(LocationLayout u, String code) => switch (code) {
    'OWNER_PERMISSION_DENIED' => u.l(
      'You do not have permission for this action.',
      'Huna ruhusa ya kufanya hivi.',
    ),
    'ROUTER_RESTART_DISABLED' => u.l(
      'Remote restart is turned off in WashaSpot.',
      'Kuanzisha ruta upya kwa mbali kumezimwa kwenye WashaSpot.',
    ),
    'ROUTER_RESTART_PERMISSION' => u.l(
      'An installer must allow remote restart on this router.',
      'Fundi anahitaji kuruhusu kuanzisha ruta hii upya kwa mbali.',
    ),
    'ROUTER_RESTART_PENDING' => u.l(
      'Check the previous restart in Activity.',
      'Kagua ombi la awali kwenye Shughuli.',
    ),
    'GUEST_NETWORK_REQUIRED' => u.l(
      'Finish guest Wi-Fi setup for this router first.',
      'Kamilisha usanidi wa Wi-Fi ya wageni kwenye ruta hii kwanza.',
    ),
    'ROUTER_READ_ONLY' => u.l(
      'This router allows monitoring only.',
      'Ruta hii inaruhusu ufuatiliaji pekee.',
    ),
    'ROUTER_CONNECTION_REQUIRED' || 'ROUTER_SERIAL_REQUIRED' => u.l(
      'Check the router connection and registration.',
      'Kagua muunganisho na usajili wa ruta.',
    ),
    'ROUTER_ACTION_GATEWAY_MISSING' => u.l(
      'The router control service is not configured.',
      'Huduma ya udhibiti wa ruta haijasanidiwa.',
    ),
    _ => AppStrings.of(context).text('routerControlsDisabled'),
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          widget.action != 'SHUTDOWN' &&
          widget.router.routerId != null) {
        _advanceApi(AppStrings.read(context));
      }
    });
  }

  Future<void> _advanceApi(AppStrings strings) async {
    if (_isWorking || _blocked != null) return;
    if (widget.action == 'SHUTDOWN') {
      setState(() => _errorMessage = strings.text("routerDetailsUnavailable"));
      return;
    }
    final routerId = widget.router.routerId;
    if (routerId == null) return;
    setState(() {
      _isWorking = true;

      _errorMessage = null;
    });
    try {
      final repository = context.read<RouterActionRepository>();
      if (_impactPreview == null) {
        final impact = await repository.fetchRouterActionImpact(
          routerId: routerId,
          action: widget.action,
        );
        if (impact.previewId.isEmpty || impact.action != (widget.action)) {
          throw const OwnerRepositoryException('invalidApiResponse');
        }
        if (mounted) {
          setState(() {
            _impactPreview = impact;
            _blocked = impact.blockedReason;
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
        if (result.requestId.isEmpty || result.action != widget.action) {
          throw const OwnerRepositoryException('invalidApiResponse');
        }
        if (mounted) {
          setState(() {
            _apiAction = result;
            _apiRequestId = result.requestId;
          });
        }
      } else {
        final result = await repository.fetchRouterActionStatus(
          routerId: routerId,
          requestId: _apiRequestId!,
        );
        if (result.action != widget.action ||
            result.requestId != _apiRequestId) {
          throw const OwnerRepositoryException('invalidApiResponse');
        }
        if (mounted) setState(() => _apiAction = result);
      }
    } on OwnerRepositoryException catch (error) {
      if (mounted) {
        setState(() {
          if (_apiAction == null &&
              const {
                'ROUTER_INTEGRATION_DISABLED',
                'ROUTER_READ_ONLY',
                'ROUTER_ACTIONS_DISABLED',
                'ROUTER_RESTART_DISABLED',
                'ROUTER_RESTART_PENDING',
                'ROUTER_SERIAL_REQUIRED',
                'ROUTER_CONNECTION_REQUIRED',
                'GUEST_NETWORK_REQUIRED',
                'ROUTER_ACTION_GATEWAY_MISSING',
                'OWNER_PERMISSION_DENIED',
              }.contains(error.apiCode)) {
            _blocked = error.apiCode;
          } else if (error.apiCode == 'IMPACT_PREVIEW_STALE') {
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
          _errorMessage = strings.text('apiRequestFailed');
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isWorking = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = LocationLayout(context), t = AppStrings.of(context).text;
    final router = widget.router;
    final off = widget.action == 'SHUTDOWN',
        resume = widget.action == 'RESUME_GUEST_WIFI',
        reboot = widget.action == 'REBOOT';
    final icon = off
        ? Icons.power_settings_new_rounded
        : resume
        ? Icons.play_arrow_rounded
        : reboot
        ? Icons.restart_alt_rounded
        : Icons.pause_rounded;
    final name = off
        ? u.l('Shut down', 'Zima ruta')
        : resume
        ? u.l('Resume Wi-Fi', 'Washa Wi-Fi')
        : reboot
        ? u.l('Restart router', 'Anzisha ruta upya')
        : u.l('Pause guest Wi-Fi', 'Sitisha Wi-Fi');
    final impact = off
        ? u.l(
            'Someone must switch the router back on at the location.',
            'Mtu atalazimika kuwasha ruta tena kwenye eneo.',
          )
        : resume
        ? u.l(
            'New guests can sign in once confirmed.',
            'Wageni wataingia baada ya uthibitisho.',
          )
        : reboot
        ? u.l(
            'Everyone will lose their connection briefly.',
            'Wateja wote watakatika kwa muda.',
          )
        : u.l(
            'New guest sign-ins will stop.',
            'Wageni wapya hawataweza kuingia.',
          );
    final pending = _apiAction?.status == 'REQUESTED',
        confirmed = _apiAction?.status == 'CONFIRMED',
        failed = _apiAction?.status == 'FAILED',
        unknown = _apiAction != null && !pending && !confirmed && !failed;
    final status = unknown
        ? u.l('Unknown', 'Haijulikani')
        : pending
        ? u.l('Pending', 'Inasubiri')
        : confirmed
        ? u.verified
        : t('actionFailed');
    final preview = _impactPreview;
    final sent = _apiAction != null;
    final identity = u.l('Verify identity', 'Thibitisha utambulisho');
    void back() => Navigator.of(context).pop(sent);
    return PopScope(
      canPop: !_isWorking && !sent,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && !_isWorking) back();
      },
      child: u.page(
        sent
            ? pending
                  ? u.l('Request sent', 'Ombi limetumwa')
                  : unknown
                  ? u.l('Not verified', 'Haijathibitishwa')
                  : status
            : _identity
            ? identity
            : u.review,
        [
          u.contextRow('${router.site}  ·  ${router.name}'),
          u.gap(19),
          if (off) ...[
            u.note(
              Icons.science_outlined,
              u.l('Test environment only', 'Majaribio pekee'),
              warn: true,
            ),
            u.gap(18),
          ],
          u.box(
            u.col([
              Center(
                child: u.disc(
                  unknown
                      ? Icons.help_outline_rounded
                      : pending
                      ? Icons.schedule_rounded
                      : confirmed
                      ? Icons.done
                      : icon,
                  d: 64,
                  r: 32,
                  fill: off || failed
                      ? u.v.dangerSurface
                      : pending || unknown
                      ? u.v.warningSurface
                      : u.mint,
                  tint: off || failed
                      ? u.v.danger
                      : pending || unknown
                      ? u.v.warning
                      : u.accent,
                ),
              ),
              u.gap(16),
              u.txt(name, 22, u.ink, heavy, TextAlign.center),
              u.gap(10),
              u.txt(
                unknown
                    ? u.l(
                        'We could not confirm the result. Check the status before trying again.',
                        'Matokeo hayajathibitishwa. Kagua hali kabla ya kurudia.',
                      )
                    : pending
                    ? u.l(
                        'Waiting for the router to confirm.',
                        'Tunasubiri uthibitisho kutoka kwenye ruta.',
                      )
                    : confirmed
                    ? t(
                        resume
                            ? 'resumeConfirmed'
                            : reboot
                            ? 'routerActionConfirmedShort'
                            : 'guestWifiPaused',
                      )
                    : failed
                    ? _apiAction?.errorCode == 'ROUTER_RESTART_PERMISSION'
                          ? _reason(u, 'ROUTER_RESTART_PERMISSION')
                          : t('routerActionFailedShort')
                    : impact,
                15,
                u.muted,
                reg,
                TextAlign.center,
              ),
              u.gap(18),
              u.line(),
              u.detail(
                sent
                    ? u.l('Status', 'Hali')
                    : u.l('Connected now', 'Mtandaoni'),
                sent
                    ? status
                    : preview?.impactCountVerified == true
                    ? '${preview!.affectedActiveSessions}'
                    : '—',
              ),
            ]),
            y: 24,
          ),
          if (_identity && !sent) ...[
            u.gap(23),
            u.field(
              u.l('Verification code', 'Msimbo wa uthibitisho'),
              _code,
              icon: Icons.shield_outlined,
              obscure: true,
              enabled: false,
              hint: '•   •   •   •   •   •',
            ),
          ],
          if (!sent && preview != null && !preview.impactCountVerified)
            u.note(
              Icons.info_outline,
              u.l(
                'The session count is incomplete.',
                'Idadi ya miunganisho haijakamilika.',
              ),
              warn: true,
            ),
          if (_blocked != null) ...[
            u.gap(14),
            u.note(Icons.info_outline, _reason(u, _blocked!), warn: true),
          ],
          if (_errorMessage != null || router.routerId == null) ...[
            u.gap(12),
            u.txt(
              _errorMessage ?? t('routerDetailsUnavailable'),
              15,
              u.v.danger,
            ),
          ],
        ],
        onBack: _isWorking ? () {} : back,
        actions: [
          if (_demoShutdown)
            u.primary(
              sent
                  ? u.check
                  : _identity
                  ? u.review
                  : identity,
              ic: sent ? Icons.refresh : icon,
              onPressed: _previewShutdown,
            ),
          if (_blocked != null)
            u.primary(
              u.l('Check availability', 'Kagua upatikanaji'),
              ic: Icons.refresh,
              onPressed: () {
                setState(() {
                  _blocked = null;
                  _impactPreview = null;
                  _actionKey = null;
                });
                _advanceApi(AppStrings.read(context));
              },
            ),
          if (_blocked == null &&
              !off &&
              router.routerId != null &&
              !confirmed &&
              !failed)
            u.primary(
              sent
                  ? u.check
                  : preview == null
                  ? u.retry
                  : name,
              ic: sent ? Icons.refresh : icon,
              loading: _isWorking,
              onPressed: () => _advanceApi(AppStrings.read(context)),
            ),
          if (sent && !pending)
            u.secondary(
              u.history,
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => RouterActionHistoryPage(
                    router: router,
                    backToRouterDepth: resume ? 2 : 3,
                  ),
                ),
              ),
            ),
          if (confirmed || failed)
            u.primary(u.routerDetail, onPressed: back)
          else
            u.secondary(
              sent ? u.routerDetail : u.cancel,
              onPressed: _isWorking ? null : back,
            ),
        ],
      ),
    );
  }
}
