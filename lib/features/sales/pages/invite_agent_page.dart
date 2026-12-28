import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/secondary_text_button.dart';

class InviteAgentPage extends StatefulWidget {
  const InviteAgentPage({super.key});
  @override
  State<InviteAgentPage> createState() => _InviteAgentPageState();
}

class _InviteAgentPageState extends State<InviteAgentPage> {
  final _emailController = TextEditingController();
  late Future<List<OwnerSite>> _sites;
  final Set<String> _selectedSites = {};
  bool _sent = false;
  bool _busy = false;
  String? _error;
  String? _idempotencyKey;

  @override
  void initState() {
    super.initState();
    _sites = context.read<SiteRepository>().fetchSites();
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final email = _emailController.text.trim();
    if (!email.contains('@') || _selectedSites.isEmpty) {
      setState(() => _error = AppStrings.of(context).text('agentFormInvalid'));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final agent = await context.read<AgentRepository>().createAgent(
        name: email.split('@').first,
        email: email,
        siteIds: _selectedSites.toList(),
        voucherBatchIds: const [],
        idempotencyKey: _idempotencyKey ??=
            'agent-${DateTime.now().microsecondsSinceEpoch}',
      );
      if (mounted) {
        setState(() {
          _sent = agent.invitationStatus == 'PENDING_ACCEPTANCE';
          if (_sent) {
            _idempotencyKey = null;
          }
        });
      }
    } on OwnerRepositoryException catch (error) {
      if (mounted) {
        setState(() => _error = AppStrings.of(context).text(error.messageKey));
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = AppStrings.of(context).text('agentsLoadFailed'),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: OwnerAppBar(
        title: _sent
            ? strings.text('invitationSent')
            : strings.text('inviteAgent'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _sent
                    ? Text(
                        strings.text('agentPendingAcceptance'),
                        style: theme.textTheme.bodyMedium,
                      )
                    : ListView(
                        children: [
                          Text(
                            strings.businessSubscriptionLabel(context),
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 17),
                          Text(
                            strings.text('emailAddress'),
                            style: theme.textTheme.labelLarge,
                          ),
                          const SizedBox(height: 7),
                          TextField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            onChanged: (_) => _idempotencyKey = null,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            strings.text('siteAccess'),
                            style: theme.textTheme.labelLarge,
                          ),
                          FutureBuilder<List<OwnerSite>>(
                            future: _sites,
                            builder: (context, snapshot) {
                              if (snapshot.connectionState !=
                                  ConnectionState.done) {
                                return const LinearProgressIndicator();
                              }
                              if (snapshot.hasError) {
                                return Text(strings.text('agentsLoadFailed'));
                              }
                              return Column(
                                children: [
                                  for (final site in snapshot.data ?? const [])
                                    CheckboxListTile(
                                      value: _selectedSites.contains(
                                        site.siteId,
                                      ),
                                      onChanged: (value) => setState(() {
                                        _idempotencyKey = null;
                                        if (value == true) {
                                          _selectedSites.add(site.siteId);
                                        } else {
                                          _selectedSites.remove(site.siteId);
                                        }
                                      }),
                                      title: Text(site.name),
                                      contentPadding: EdgeInsets.zero,
                                    ),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 10),
                          Text(
                            strings.text('role'),
                            style: theme.textTheme.labelLarge,
                          ),
                          const SizedBox(height: 7),
                          Card(
                            child: ListTile(
                              title: Text(strings.text('salesAgentRole')),
                            ),
                          ),
                          if (_error != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: Text(
                                _error!,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.error,
                                ),
                              ),
                            ),
                        ],
                      ),
              ),
              const Divider(),
              PrimaryButton(
                label: _busy
                    ? strings.text('loading')
                    : _sent
                    ? strings.text('viewAgents')
                    : strings.text('sendInvitation'),
                onPressed: _busy
                    ? null
                    : _sent
                    ? () => Navigator.of(context).pop()
                    : _send,
              ),
              Center(
                child: SecondaryTextButton(
                  label: strings.text(_sent ? 'backToSales' : 'cancel'),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
