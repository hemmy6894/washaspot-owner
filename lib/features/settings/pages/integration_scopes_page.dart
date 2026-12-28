import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/owner_app_bar.dart';

class IntegrationScopesPage extends StatelessWidget {
  const IntegrationScopesPage({super.key, required this.integration});
  final Map<String, Object?> integration;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final scopes = (integration['scopes'] as List<Object?>? ?? const []).map((scope) => scope.toString()).toList();
    return Scaffold(appBar: OwnerAppBar(title: integration['name']?.toString() ?? strings.text('integrationsAndApi')), body: ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 20), children: [
      Text(integration['status']?.toString() ?? 'UNKNOWN', style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 14),
      NoticeCard(title: integration['credential_present'] == true ? strings.text('connectionActive') : strings.text('notConfigured'), message: strings.text('credentialValueNotDisplayed'), color: Theme.of(context).colorScheme.primary, surface: Theme.of(context).colorScheme.surfaceContainerHighest),
      const SizedBox(height: 14),
      Text(strings.text('authorizedScope'), style: Theme.of(context).textTheme.titleSmall),
      if (scopes.isEmpty) Text(strings.text('noIntegrationScopes')) else for (final scope in scopes) Text(scope),
      const SizedBox(height: 18),
      Text(strings.text('integrationMetadataOnly')),
    ]));
  }
}
