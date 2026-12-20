import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import 'router_action_detail_page.dart';

class RouterActionHistoryPage extends StatelessWidget {
  const RouterActionHistoryPage({super.key, required this.router});

  final RouterSummary router;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      appBar: OwnerAppBar(title: strings.text('routerActionHistory')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
        children: [
          Text('${router.name} · ${router.site}', style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 12),
          _HistoryTile(
            requestId: 'DEMO-ACT-043',
            action: strings.text('rebootRouter'),
            status: strings.text('verifiedRecovery'),
            time: '10:11 EAT',
            isVerified: true,
          ),
          _HistoryTile(
            requestId: 'DEMO-ACT-044',
            action: strings.text('shutdownRouter'),
            status: strings.text('notVerified'),
            time: '11:05 EAT',
            isVerified: false,
          ),
        ],
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.requestId, required this.action, required this.status, required this.time, required this.isVerified});

  final String requestId;
  final String action;
  final String status;
  final String time;
  final bool isVerified;

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          title: Text('$requestId · $action'),
          subtitle: Text('$status · $time'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => Navigator.of(context).push<void>(
            MaterialPageRoute<void>(
              builder: (_) => RouterActionDetailPage(requestId: requestId, action: action, status: status, isVerified: isVerified),
            ),
          ),
        ),
      );
}
