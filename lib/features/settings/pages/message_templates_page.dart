import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import 'template_editor_page.dart';
import 'template_versions_page.dart';

class MessageTemplatesPage extends StatelessWidget {
  const MessageTemplatesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      appBar: OwnerAppBar(title: strings.text('messageTemplates')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
        children: [
          Text(strings.text('manageApprovedMessages'), style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.sms_outlined),
              title: Text('${strings.text('passReceipt')} · SMS'),
              subtitle: Text('${strings.text('templateVersion')} · Draft 03'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: (_) => const TemplateEditorPage())),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(onPressed: () => Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: (_) => const TemplateVersionsPage())), icon: const Icon(Icons.history_rounded), label: Text(strings.text('viewPublishedVersions'))),
        ],
      ),
    );
  }
}
