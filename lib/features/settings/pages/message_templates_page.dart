import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import 'template_editor_page.dart';
import 'template_versions_page.dart';

class MessageTemplatesPage extends StatefulWidget {
  const MessageTemplatesPage({super.key});
  @override
  State<MessageTemplatesPage> createState() => _MessageTemplatesPageState();
}

class _MessageTemplatesPageState extends State<MessageTemplatesPage> {
  late Future<List<Map<String, Object?>>> _templates;
  @override
  void initState() { super.initState(); _load(); }
  void _load() => _templates = context.read<OwnerSettingsRepository>().fetchTemplates();

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(appBar: OwnerAppBar(title: strings.text('messageTemplates')), body: ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 20), children: [
      Text(strings.text('manageApprovedMessages'), style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 12),
      FutureBuilder<List<Map<String, Object?>>>(future: _templates, builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) return const Card(child: ListTile(leading: CircularProgressIndicator(), title: Text('Loading templates')));
        if (snapshot.hasError) return Card(child: ListTile(title: Text(strings.text('templatesLoadFailed')), trailing: IconButton(onPressed: () => setState(() { _load(); }), icon: const Icon(Icons.refresh))));
        final templates = snapshot.data ?? const [];
        if (templates.isEmpty) return Card(child: ListTile(title: Text(strings.text('noTemplates'))));
        return Column(children: [for (final template in templates) Card(child: ListTile(
          leading: const Icon(Icons.sms_outlined),
          title: Text(template['name']?.toString() ?? ''),
          subtitle: Text('${template['channel'] ?? ''} · ${strings.text('templateVersion')} ${template['published_version_number'] ?? '-'}'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: (_) => TemplateEditorPage(template: template))),
        ))]);
      }),
      const SizedBox(height: 10),
      OutlinedButton.icon(onPressed: () async {
        final templates = await context.read<OwnerSettingsRepository>().fetchTemplates();
        if (!context.mounted || templates.isEmpty) return;
        await Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: (_) => TemplateVersionsPage(templateId: templates.first['template_id'].toString())));
      }, icon: const Icon(Icons.history_rounded), label: Text(strings.text('viewPublishedVersions'))),
    ]));
  }
}
