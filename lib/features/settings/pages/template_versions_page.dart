import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/owner_app_bar.dart';

class TemplateVersionsPage extends StatefulWidget {
  const TemplateVersionsPage({super.key, required this.templateId});
  final String templateId;
  @override
  State<TemplateVersionsPage> createState() => _TemplateVersionsPageState();
}

class _TemplateVersionsPageState extends State<TemplateVersionsPage> {
  late Future<List<Map<String, Object?>>> _versions;
  @override
  void initState() { super.initState(); _load(); }
  void _load() => _versions = context.read<OwnerSettingsRepository>().fetchTemplateVersions(widget.templateId);

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(appBar: OwnerAppBar(title: strings.text('templateVersions')), body: FutureBuilder<List<Map<String, Object?>>>(future: _versions, builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
      if (snapshot.hasError) return Center(child: Text(strings.text('templatesLoadFailed')));
      final versions = snapshot.data ?? const [];
      if (versions.isEmpty) return Center(child: Text(strings.text('noTemplateVersions')));
      return ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 20), children: [for (final version in versions) Card(child: ListTile(
        title: Text('${strings.text('templateVersion')} ${version['version_number'] ?? ''} · ${version['status'] ?? ''}'),
        subtitle: Text(version['created_at']?.toString() ?? ''),
      ))]);
    }));
  }
}
