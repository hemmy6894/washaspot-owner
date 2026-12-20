import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../app/washaspot_theme.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/secondary_text_button.dart';
import 'active_customers_page.dart';
import 'router_action_history_page.dart';
import 'router_controls_page.dart';

class RouterDetailPage extends StatefulWidget {
  const RouterDetailPage({super.key, required this.router});

  final RouterSummary router;

  @override
  State<RouterDetailPage> createState() => _RouterDetailPageState();
}

class _RouterDetailPageState extends State<RouterDetailPage> {
  bool _statusChecked = false;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final router = widget.router;
    final isStale = router.minutesSinceReport > 5;
    final routerTitle = router.name.replaceFirst(
      'Router',
      strings.text('router'),
    );
    return Scaffold(
      appBar: OwnerAppBar(
        title: isStale ? strings.text('routerNotResponding') : routerTitle,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 3, 18, 18),
                children: [
                  Text(
                    '${router.site} · ${strings.text('lastReportedPlural', {'count': router.minutesSinceReport})}',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 17),
                  if (isStale) ...[
                    NoticeCard(
                      title: strings.text('weCantReachRouter'),
                      message: strings.text(
                        'routerReachabilityDoesNotMeanWifiOff',
                      ),
                      color: context.ownerColors.warning,
                      surface: context.ownerColors.warningSurface,
                      icon: null,
                      showAccentBar: true,
                    ),
                    const SizedBox(height: 10),
                    NoticeCard(
                      title: strings.text('whatToDoNext'),
                      message: strings.text('checkAgainAskOnSite'),
                      color: theme.colorScheme.onSurface,
                      surface: theme.colorScheme.surface,
                      icon: null,
                      borderColor: theme.colorScheme.outline,
                    ),
                  ] else ...[
                    NoticeCard(
                      title: strings.text('guestWifiActive'),
                      message: strings.text('peopleConnected', {'count': 32}),
                      color: context.ownerColors.success,
                      surface: context.ownerColors.successSurface,
                      icon: null,
                      showAccentBar: true,
                    ),
                    const SizedBox(height: 11),
                    NoticeCard(
                      title: strings.text('existingPassesExpire'),
                      message: strings.text('checkConnectedUsers'),
                      color: theme.colorScheme.onSurface,
                      surface: theme.colorScheme.surface,
                      icon: null,
                      borderColor: theme.colorScheme.outline,
                    ),
                  ],
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 9),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: theme.colorScheme.outline),
                ),
              ),
              child: Column(
                children: [
                  PrimaryButton(
                    label: strings.text(
                      isStale ? 'checkRouterStatus' : 'openRouterControls',
                    ),
                    onPressed: isStale
                        ? () => _checkRouterStatus(strings)
                        : () => Navigator.of(context).push<void>(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  RouterControlsPage(router: router),
                            ),
                          ),
                  ),
                  const SizedBox(height: 4),
                  SecondaryTextButton(
                    label: strings.text(
                      isStale ? 'viewActionHistory' : 'connectedUsersUptime',
                    ),
                    onPressed: isStale
                        ? () => Navigator.of(context).push<void>(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  RouterActionHistoryPage(router: router),
                            ),
                          )
                        : () => Navigator.of(context).push<void>(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  ActiveCustomersPage(router: router),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _checkRouterStatus(AppStrings strings) {
    setState(() => _statusChecked = true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          strings.text('routerStillUnreachable'),
        ),
      ),
    );
  }
}
