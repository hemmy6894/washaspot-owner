import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import 'integration_scopes_page.dart';
import 'customer_payments_page.dart';

class IntegrationsPage extends StatefulWidget {
  const IntegrationsPage({super.key});
  @override
  State<IntegrationsPage> createState() => _IntegrationsPageState();
}

class _IntegrationsPageState extends State<IntegrationsPage> {
  late Future<List<Map<String, Object?>>> _integrations;
  late Future<Map<String, Object?>> _status;
  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final repository = context.read<OwnerSettingsRepository>();
    _integrations = repository.fetchIntegrations();
    _status = repository.fetchIntegrationStatus();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      appBar: OwnerAppBar(title: strings.text('integrationsAndApi')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
        children: [
          Text(
            strings.text('approvedBusinessConnections'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          FutureBuilder<Map<String, Object?>>(
            future: _status,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return Card(
                  child: ListTile(
                    leading: const CircularProgressIndicator(),
                    title: Text(strings.text('providerCheck')),
                  ),
                );
              }
              if (snapshot.hasError) {
                return Card(
                  child: ListTile(
                    title: Text(strings.text('integrationsLoadFailed')),
                    trailing: IconButton(
                      onPressed: () => setState(_load),
                      icon: const Icon(Icons.refresh),
                    ),
                  ),
                );
              }
              final status = snapshot.data ?? const {};
              return Card(
                child: ListTile(
                  title: Text(status['provider']?.toString() ?? 'PALMPESA'),
                  subtitle: Text(
                    strings.locale.languageCode == 'sw'
                        ? 'Malipo ya wateja'
                        : 'Customer payments',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => const CustomerPaymentsPage(),
                    ),
                  ),
                ),
              );
            },
          ),
          FutureBuilder<List<Map<String, Object?>>>(
            future: _integrations,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const LinearProgressIndicator();
              }
              if (snapshot.hasError) {
                return Text(strings.text('integrationsLoadFailed'));
              }
              final items = snapshot.data ?? const [];
              if (items.isEmpty) {
                return Card(
                  child: ListTile(title: Text(strings.text('noIntegrations'))),
                );
              }
              return Column(
                children: [
                  for (final item in items)
                    Card(
                      child: ListTile(
                        title: Text(item['name']?.toString() ?? ''),
                        subtitle: Text(
                          '${item['status'] ?? 'UNKNOWN'} · ${strings.text('readOnly')}',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => Navigator.of(context).push<void>(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                IntegrationScopesPage(integration: item),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
