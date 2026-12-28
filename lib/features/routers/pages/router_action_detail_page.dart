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

  void _selectTab(int index) {
    final app = context.read<AppController>();
    Navigator.of(context).popUntil((route) => route.isFirst);
    app.requestTab(index);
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
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final status = _snapshot.status;
    final confirmed = status == 'CONFIRMED';
    final failed = status == 'FAILED';
    final color = confirmed
        ? context.ownerColors.success
        : failed
        ? context.ownerColors.danger
        : context.ownerColors.warning;
    final surface = confirmed
        ? context.ownerColors.successSurface
        : failed
        ? context.ownerColors.dangerSurface
        : context.ownerColors.warningSurface;
    final actionName = routerActionLabel(strings, _snapshot.action);
    final requestTitle = strings.text('requestIdLabel');
    return Scaffold(
      appBar: OwnerAppBar(
        title: '$requestTitle ${_snapshot.requestId}',
        showDivider: true,
      ),
      bottomNavigationBar: OwnerBottomNavigation(
        selectedIndex: 1,
        hasAccess: context.watch<AppController>().hasSubscriptionAccess,
        onDestinationSelected: _selectTab,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${widget.router.name} · ${_snapshot.action == 'SHUTDOWN' ? strings.text('stagingLabel') : widget.router.site}',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.text('actionRequestLabel', {
                            'action': actionName,
                          }),
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          strings.text('actionRequestedAtTime', {
                            'time': routerActionTime(
                              strings,
                              _snapshot.requestedAt,
                            ),
                          }),
                          style: theme.textTheme.bodySmall,
                        ),
                        if (_snapshot.requestId.length > 22) ...[
                          const SizedBox(height: 5),
                          Text(
                            _snapshot.requestId,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              NoticeCard(
                title: routerActionStatusLabel(
                  strings,
                  _snapshot,
                  checked: _hasCheckedStatus,
                ),
                message: _noticeMessage(strings),
                color: color,
                surface: surface,
                icon: null,
                showAccentBar: true,
              ),
              if (_errorKey != null) ...[
                const SizedBox(height: 12),
                NoticeCard(
                  title: strings.text('routerActionHistoryUnavailable'),
                  message: strings.text(_errorKey!),
                  color: context.ownerColors.warning,
                  surface: context.ownerColors.warningSurface,
                  icon: null,
                  showAccentBar: true,
                ),
              ],
              const Spacer(),
              PrimaryButton(
                label: strings.text(
                  _isChecking ? 'loading' : 'checkStatusOnly',
                ),
                onPressed: _isChecking ? null : _checkStatus,
              ),
              const SizedBox(height: 5),
              SecondaryTextButton(
                label: strings.text('backToActionHistory'),
                foregroundColor: context.ownerColors.accent,
                onPressed: _isChecking
                    ? null
                    : () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
