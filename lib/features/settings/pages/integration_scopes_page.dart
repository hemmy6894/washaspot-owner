import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/owner_app_bar.dart';

class IntegrationScopesPage extends StatelessWidget {
  const IntegrationScopesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      appBar: OwnerAppBar(title: strings.text('reportingClient')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
        children: [
          Text('${strings.text('readOnly')} · ${strings.text('siteMikocheni')}', style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 14),
          NoticeCard(title: strings.text('connectionActive'), message: strings.text('credentialValueNotDisplayed'), color: Theme.of(context).colorScheme.primary, surface: Theme.of(context).colorScheme.surfaceContainerHighest),
          const SizedBox(height: 14),
          Text(strings.text('authorizedScope'), style: Theme.of(context).textTheme.titleSmall),
          Text(strings.text('salesReportsOnlyNoRouterAccess')),
          const SizedBox(height: 18),
          Text(strings.text('recentActivity'), style: Theme.of(context).textTheme.titleSmall),
          Text(strings.text('reportReadAt1030')),
        ],
      ),
    );
  }
}
