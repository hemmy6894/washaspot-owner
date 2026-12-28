import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_controller.dart';
import '../../../app/app_strings.dart';
import '../../../app/washaspot_theme.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/owner_bottom_navigation.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/secondary_text_button.dart';
import '../router_action_display.dart';
import 'router_action_detail_page.dart';

class RouterActionHistoryPage extends StatefulWidget {
  const RouterActionHistoryPage({
    super.key,
    required this.router,
    this.backToRouterDepth = 1,
  });

  final RouterSummary router;
  final int backToRouterDepth;

  @override
  State<RouterActionHistoryPage> createState() =>
      _RouterActionHistoryPageState();
}

class _RouterActionHistoryPageState extends State<RouterActionHistoryPage> {
  late Future<List<RouterActionSnapshot>> _history;
  String? _selectedRequestId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final routerId = widget.router.routerId;
    _history = routerId == null || routerId.isEmpty
        ? Future<List<RouterActionSnapshot>>.value(const [])
        : context.read<RouterActionRepository>().fetchRouterActionHistory(
            routerId: routerId,
          );
  }

  Future<void> _openDetail(RouterActionSnapshot action) async {
    final routerId = widget.router.routerId;
    if (routerId == null || routerId.isEmpty) return;
    _selectedRequestId = action.requestId;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => RouterActionDetailPage(
          router: widget.router,
          actionSnapshot: action,
        ),
      ),
    );
    if (mounted) setState(_load);
  }

  void _selectTab(int index) {
    final app = context.read<AppController>();
    Navigator.of(context).popUntil((route) => route.isFirst);
    app.requestTab(index);
  }

  void _backToRouter() {
    var remaining = widget.backToRouterDepth;
    Navigator.of(context)
        .popUntil((route) => route.isFirst || remaining-- <= 0);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: OwnerAppBar(
        title: strings.text('routerActionHistory'),
        showDivider: true,
      ),
      bottomNavigationBar: OwnerBottomNavigation(
        selectedIndex: 1,
        hasAccess: context.watch<AppController>().hasSubscriptionAccess,
        onDestinationSelected: _selectTab,
      ),
      body: SafeArea(
        child: FutureBuilder<List<RouterActionSnapshot>>(
          future: _history,
          builder: (context, snapshot) {
            final actions = snapshot.data ?? const <RouterActionSnapshot>[];
            RouterActionSnapshot? selected;
            for (final action in actions) {
              if (action.requestId == _selectedRequestId) selected = action;
            }
            if (selected == null && actions.isNotEmpty) {
              selected = actions.firstWhere(
                (action) => action.status != 'CONFIRMED',
                orElse: () => actions.first,
              );
            }
            return Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${widget.router.name} · ${widget.router.site}',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 18),
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.zero,
                      children: [
                        if (widget.router.routerId == null ||
                            widget.router.routerId!.isEmpty)
                          Text(strings.text('routerHistoryUnavailable'))
                        else if (snapshot.connectionState !=
                            ConnectionState.done)
                          const Center(child: CircularProgressIndicator())
                        else if (snapshot.hasError)
                          Column(
                            children: [
                              Text(
                                strings.text('routerActionHistoryUnavailable'),
                              ),
                              const SizedBox(height: 8),
                              TextButton(
                                onPressed: () => setState(_load),
                                child: Text(strings.text('retry')),
                              ),
                            ],
                          )
                        else if (actions.isEmpty)
                          Text(strings.text('noRouterActions'))
                        else
                          Card(
                            child: Column(
                              children: [
                                for (
                                  var index = 0;
                                  index < actions.length;
                                  index++
                                ) ...[
                                  if (index > 0)
                                    const Divider(
                                      height: 1,
                                      indent: 16,
                                      endIndent: 16,
                                    ),
                                  ListTile(
                                    title: Text(
                                      '${actions[index].requestId} · ${routerActionLabel(strings, actions[index].action)}',
                                    ),
                                    subtitle: Text(
                                      '${routerActionStatusLabel(strings, actions[index])} · ${routerActionTime(strings, actions[index].requestedAt)}',
                                    ),
                                    trailing: const Icon(
                                      Icons.chevron_right_rounded,
                                    ),
                                    onTap: () => _openDetail(actions[index]),
                                  ),
                                ],
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  PrimaryButton(
                    label: strings.text('openRequestDetails'),
                    enabled:
                        selected != null &&
                        snapshot.connectionState == ConnectionState.done &&
                        !snapshot.hasError,
                    onPressed: selected == null
                        ? null
                        : () => _openDetail(selected!),
                  ),
                  const SizedBox(height: 5),
                  SecondaryTextButton(
                    label: strings.text('backToRouter'),
                    foregroundColor: context.ownerColors.accent,
                    onPressed: _backToRouter,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
