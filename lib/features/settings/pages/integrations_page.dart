import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import 'integration_scopes_page.dart';

class IntegrationsPage extends StatelessWidget {
  const IntegrationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      appBar: OwnerAppBar(title: strings.text('integrationsAndApi')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
        children: [
          Text(strings.text('approvedBusinessConnections'), style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              title: Text(strings.text('reportingClient')),
              subtitle: Text('${strings.text('readOnly')} · ${strings.text('siteMikocheni')} · ${strings.text('activeStatus')}'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: (_) => const IntegrationScopesPage())),
            ),
          ),
        ],
      ),
    );
  }
}
