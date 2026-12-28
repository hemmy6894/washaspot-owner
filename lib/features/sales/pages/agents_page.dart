import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/primary_button.dart';
import 'agent_detail_page.dart';
import 'invite_agent_page.dart';

class AgentsPage extends StatefulWidget {
  const AgentsPage({super.key});
  @override
  State<AgentsPage> createState() => _AgentsPageState();
}

class _AgentsPageState extends State<AgentsPage> {
  late Future<List<OwnerAgent>> _agents;
  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() => _agents = context.read<AgentRepository>().fetchAgents();

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      appBar: OwnerAppBar(title: strings.text('resellersAndAgents')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
        children: [
          Text(
            strings.text('manageAssignedSalesAccess'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          FutureBuilder<List<OwnerAgent>>(
            future: _agents,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Card(
                  child: ListTile(
                    leading: CircularProgressIndicator(),
                    title: Text('Loading agents'),
                  ),
                );
              }
              if (snapshot.hasError) {
                return Card(
                  child: ListTile(
                    title: Text(strings.text('agentsLoadFailed')),
                    trailing: IconButton(
                      onPressed: () => setState(_load),
                      icon: const Icon(Icons.refresh),
                    ),
                  ),
                );
              }
              final agents = snapshot.data ?? const [];
              if (agents.isEmpty) {
                return Card(
                  child: ListTile(title: Text(strings.text('noAgents'))),
                );
              }
              return Column(
                children: [
                  for (final agent in agents)
                    Card(
                      child: ListTile(
                        title: Text(agent.name),
                        subtitle: Text(
                          '${agent.status} · ${agent.invitationStatus ?? ''}',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => Navigator.of(context).push<void>(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                AgentDetailPage(agentId: agent.agentId),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          PrimaryButton(
            label: strings.text('inviteResellerOrAgent'),
            onPressed: () async {
              await Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => const InviteAgentPage(),
                ),
              );
              if (mounted) {
                setState(() {
                  _load();
                });
              }
            },
          ),
        ],
      ),
    );
  }
}
