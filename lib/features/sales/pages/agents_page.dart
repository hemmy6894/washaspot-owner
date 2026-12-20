import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/primary_button.dart';
import 'agent_detail_page.dart';
import 'invite_agent_page.dart';

class AgentsPage extends StatelessWidget {
  const AgentsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      appBar: OwnerAppBar(title: strings.text('resellersAndAgents')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
        children: [
          Text(strings.text('manageAssignedSalesAccess'), style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 12),
          Card(child: ListTile(title: Text(strings.text('resellerA')), subtitle: Text(strings.text('resellerSummary')))),
          Card(
            child: ListTile(
              title: Text(strings.text('agentOne')),
              subtitle: Text('${strings.text('activeStatus')} · ${strings.text('weekdayBatch')}'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: (_) => const AgentDetailPage())),
            ),
          ),
          const SizedBox(height: 14),
          PrimaryButton(label: strings.text('inviteResellerOrAgent'), onPressed: () => Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: (_) => const InviteAgentPage()))),
        ],
      ),
    );
  }
}
