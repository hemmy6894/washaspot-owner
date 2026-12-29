import '../../sites/location_layout.dart';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../core/data/owner_repositories.dart';
import '../router_action_display.dart';

class RouterActionDetailPage extends StatefulWidget {
  const RouterActionDetailPage({
    super.key,
    required this.router,
    required this.actionSnapshot,
  });

  final RouterSummary router;
  final RouterActionSnapshot actionSnapshot;

  @override
  State<RouterActionDetailPage> createState() => _RouterActionDetailPageState();
}

class _RouterActionDetailPageState extends State<RouterActionDetailPage> {
  late RouterActionSnapshot _snapshot = widget.actionSnapshot;
  bool _isChecking = false;
  bool _hasCheckedStatus = false;
  String? _errorKey;

  Future<void> _checkStatus() async {
    final routerId = widget.router.routerId;
    if (routerId == null || routerId.isEmpty) {
      setState(() => _errorKey = 'routerHistoryUnavailable');
      return;
    }
    setState(() {
      _isChecking = true;
      _errorKey = null;
    });
    try {
      final updated = await context
          .read<RouterActionRepository>()
          .fetchRouterActionStatus(
            routerId: routerId,
            requestId: _snapshot.requestId,
          );
      if (updated.requestId != _snapshot.requestId ||
          updated.action != _snapshot.action) {
        throw const OwnerRepositoryException('invalidApiResponse');
      }
      if (mounted) {
        setState(() {
          _snapshot = updated;
          _hasCheckedStatus = true;
        });
      }
    } on OwnerRepositoryException catch (error) {
      if (mounted) setState(() => _errorKey = error.messageKey);
    } catch (_) {
      if (mounted) setState(() => _errorKey = 'apiRequestFailed');
    } finally {
      if (mounted) setState(() => _isChecking = false);
    }
  }

  String _noticeMessage(AppStrings strings) =>
      strings.text(switch (_snapshot.status) {
        'CONFIRMED' => 'routerActionConfirmedShort',
        'REQUESTED' => 'routerActionPendingShort',
        'FAILED' => 'routerActionFailedShort',
        _ when _snapshot.action == 'SHUTDOWN' && _hasCheckedStatus =>
          'shutdownStillUnverifiedShort',
        _ when _snapshot.action == 'SHUTDOWN' => 'shutdownUnverifiedShort',
        _ => 'routerActionUnverifiedShort',
      });

  @override
  Widget build(BuildContext context) {
    final u = LocationLayout(context),
        s = AppStrings.of(context),
        router = widget.router;
    final done = _snapshot.status == 'CONFIRMED',
        reboot = _snapshot.action == 'REBOOT';
    return u.page(
      u.l('Action details', 'Maelezo ya hatua'),
      [
        u.contextRow('${router.site}  ·  ${router.name}'),
        u.gap(22),
        u.banner(
          done ? Icons.check : Icons.info_outline,
          done && reboot
              ? u.l('Restart confirmed', 'Ruta imewashwa tena')
              : routerActionStatusLabel(
                  s,
                  _snapshot,
                  checked: _hasCheckedStatus,
                ),
          _noticeMessage(s),
          warn: !done,
        ),
        u.gap(18),
        u.group([
          u.detail(
            u.l('Action', 'Hatua'),
            reboot
                ? u.l('Restart', 'Anzisha upya')
                : routerActionLabel(s, _snapshot.action),
          ),
          u.detail(
            u.l('Requested', 'Ombi limetumwa'),
            routerActionTime(s, _snapshot.requestedAt),
          ),
          if (done)
            u.detail(
              u.l('Confirmed', 'Imethibitishwa'),
              u.clock(_snapshot.confirmedAt),
            ),
        ]),
        u.gap(15),
        SelectableText(
          _snapshot.requestId,
          style: TextStyle(fontSize: 12, color: u.muted),
        ),
        if (_errorKey != null) u.txt(s.text(_errorKey!), 15, u.v.danger),
      ],
      actions: [
        if (!done)
          u.primary(u.check, onPressed: _checkStatus, loading: _isChecking),
        u.secondary(u.history, onPressed: () => Navigator.maybePop(context)),
      ],
    );
  }
}
