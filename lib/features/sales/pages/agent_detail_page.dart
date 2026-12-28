import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/primary_button.dart';

class AgentDetailPage extends StatefulWidget {
  const AgentDetailPage({super.key, required this.agentId});
  final String agentId;
  @override
  State<AgentDetailPage> createState() => _AgentDetailPageState();
}

class _AgentDetailPageState extends State<AgentDetailPage> {
  late Future<OwnerAgent> _agent;
  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() =>
      _agent = context.read<AgentRepository>().fetchAgent(widget.agentId);

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      appBar: OwnerAppBar(title: strings.text('agentOne')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
          child: FutureBuilder<OwnerAgent>(
            future: _agent,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError || snapshot.data == null) {
                return Center(child: Text(strings.text('agentsLoadFailed')));
              }
              final agent = snapshot.data!;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${agent.email ?? ''} · ${agent.status}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 17),
                  Card(
                    child: ListTile(
                      title: Text(strings.text('siteAssignment')),
                      subtitle: Text(
                        agent.siteIds.isEmpty
                            ? strings.text('noAssignedSites')
                            : agent.siteIds.join(', '),
                      ),
                    ),
                  ),
                  Card(
                    child: ListTile(
                      title: Text(strings.text('voucherAssignment')),
                      subtitle: Text(
                        agent.voucherBatchIds.isEmpty
                            ? strings.text('noAssignedBatches')
                            : agent.voucherBatchIds.join(', '),
                      ),
                    ),
                  ),
                  const Spacer(),
                  PrimaryButton(
                    label: strings.text('reviewAssignments'),
                    onPressed: () => _editAssignments(agent, strings),
                  ),
                  const SizedBox(height: 7),
                  OutlinedButton(
                    onPressed: () => _changeStatus(agent, strings),
                    child: Text(
                      strings.text(
                        agent.status == 'ACTIVE'
                            ? 'suspendAgent'
                            : 'resumeAgent',
                      ),
                    ),
                  ),
                  Center(
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(strings.text('backToSales')),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _editAssignments(OwnerAgent agent, AppStrings strings) async {
    final siteRepository = context.read<SiteRepository>();
    final voucherRepository = context.read<VoucherRepository>();
    final sites = await siteRepository.fetchSites();
    final batches = await voucherRepository.fetchVoucherBatches();
    if (!mounted) return;
    final selected = Set<String>.from(agent.siteIds);
    final selectedBatches = Set<String>.from(agent.voucherBatchIds);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 3, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.text('reviewAgentAssignments'),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                for (final site in sites)
                  CheckboxListTile(
                    value: selected.contains(site.siteId),
                    title: Text(site.name),
                    contentPadding: EdgeInsets.zero,
                    onChanged: (value) => setSheetState(() {
                      if (value == true) {
                        selected.add(site.siteId);
                      } else {
                        selected.remove(site.siteId);
                      }
                    }),
                  ),
                Text(
                  strings.text('voucherAssignment'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                for (final batch in batches)
                  CheckboxListTile(
                    value: selectedBatches.contains(batch.batchId),
                    title: Text(batch.batchId),
                    subtitle: Text(batch.status),
                    contentPadding: EdgeInsets.zero,
                    onChanged: (value) => setSheetState(() {
                      if (value == true) {
                        selectedBatches.add(batch.batchId);
                      } else {
                        selectedBatches.remove(batch.batchId);
                      }
                    }),
                  ),
                PrimaryButton(
                  label: strings.text('saveAssignments'),
                  onPressed: () async {
                    try {
                      await context.read<AgentRepository>().updateAgent(
                        agentId: agent.agentId,
                        siteIds: selected.toList(),
                        voucherBatchIds: selectedBatches.toList(),
                      );
                      if (sheetContext.mounted) {
                        Navigator.of(sheetContext).pop();
                      }
                      if (mounted) {
                        setState(() {
                          _load();
                        });
                      }
                    } catch (_) {
                      if (sheetContext.mounted) {
                        ScaffoldMessenger.of(sheetContext).showSnackBar(
                          SnackBar(
                            content: Text(strings.text('agentsLoadFailed')),
                          ),
                        );
                      }
                    }
                  },
                ),
                Center(
                  child: TextButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    child: Text(strings.text('keepCurrentAssignments')),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _changeStatus(OwnerAgent agent, AppStrings strings) async {
    final nextStatus = agent.status == 'ACTIVE' ? 'INACTIVE' : 'ACTIVE';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          strings.text(
            nextStatus == 'INACTIVE' ? 'suspendAgent' : 'resumeAgent',
          ),
        ),
        content: Text(strings.text('agentStatusChangeHint')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(strings.text('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(strings.text('confirm')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await context.read<AgentRepository>().updateAgent(
        agentId: agent.agentId,
        status: nextStatus,
      );
      if (mounted) setState(_load);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.text('agentsLoadFailed'))),
        );
      }
    }
  }
}
