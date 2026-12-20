import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../shared/widgets/owner_app_bar.dart';

class TemplateVersionsPage extends StatelessWidget {
  const TemplateVersionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      appBar: OwnerAppBar(title: strings.text('templateVersions')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
        children: [
          Text('${strings.text('passReceipt')} · SMS', style: Theme.of(context).textTheme.bodySmall),
          Card(child: ListTile(title: Text('Version 03 · ${strings.text('published')}'), subtitle: Text(strings.text('currentVersion')))),
          Card(child: ListTile(title: Text('Version 02 · ${strings.text('archived')}'), subtitle: Text(strings.text('readOnly')))),
        ],
      ),
    );
  }
}
