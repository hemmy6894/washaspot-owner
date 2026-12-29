import '../../sites/location_layout.dart';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../core/data/owner_repositories.dart';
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

  void _backToRouter() {
    var remaining = widget.backToRouterDepth;
    Navigator.of(context)
        .popUntil((route) => route.isFirst || remaining-- <= 0);
  }

  @override
  Widget build(BuildContext context) {
    final u = LocationLayout(context),
        strings = AppStrings.of(context),
        router = widget.router;
    return FutureBuilder<List<RouterActionSnapshot>>(
      future: _history,
      builder: (context, snapshot) {
        final groups = <String, List<RouterActionSnapshot>>{};
        for (final action in snapshot.data ?? const <RouterActionSnapshot>[]) {
          (groups[u.day(DateTime.tryParse(action.requestedAt ?? ''))] ??= [])
              .add(action);
        }
        return u.page(
          u.history,
          [
            u.contextRow('${router.site}  ·  ${router.name}'),
            u.gap(21),
            if (snapshot.connectionState != ConnectionState.done)
              const Center(child: CircularProgressIndicator())
            else if (router.routerId == null || router.routerId!.isEmpty)
              u.txt(strings.text('routerHistoryUnavailable'))
            else if (snapshot.hasError) ...[
              u.txt(strings.text('routerActionHistoryUnavailable')),
              u.error(snapshot.error, retryAction: () => setState(_load)),
            ] else if (groups.isEmpty)
              u.txt(strings.text('noRouterActions'))
            else
              for (final entry in groups.entries) ...[
                u.h(
                  entry.key == u.unavailable
                      ? u.l('Activity', 'Shughuli')
                      : entry.key,
                ),
                u.gap(10),
                u.group([
                  for (final a in entry.value)
                    KeyedSubtree(
                      key: ValueKey(a.requestId),
                      child: u.item(
                        switch (a.action) {
                          'PAUSE_GUEST_WIFI' => Icons.pause_rounded,
                          'RESUME_GUEST_WIFI' => Icons.play_arrow_rounded,
                          'REBOOT' => Icons.restart_alt_rounded,
                          _ => Icons.power_settings_new_rounded,
                        },
                        a.action == 'REBOOT'
                            ? u.l('Restart', 'Kuwasha upya')
                            : routerActionLabel(strings, a.action),
                        routerActionTime(strings, a.requestedAt),
                        status: a.status == 'CONFIRMED'
                            ? u.verified
                            : a.status == 'UNVERIFIED'
                            ? u.l('Unverified', 'Haijulikani')
                            : routerActionStatusLabel(strings, a),
                        level: a.status == 'CONFIRMED' ? 0 : 1,
                        onTap: () => _openDetail(a),
                      ),
                    ),
                ]),
                u.gap(24),
              ],
          ],
          actions: [
            if (widget.backToRouterDepth > 1)
              u.secondary(u.routerDetail, onPressed: _backToRouter),
          ],
        );
      },
    );
  }
}
