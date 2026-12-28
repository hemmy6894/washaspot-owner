import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import 'audit_event_detail_page.dart';

class AuditActivityPage extends StatefulWidget {
  const AuditActivityPage({super.key});
  @override
  State<AuditActivityPage> createState() => _AuditActivityPageState();
}

class _AuditActivityPageState extends State<AuditActivityPage> {
  late Future<List<Map<String, Object?>>> _events;
  @override
  void initState() { super.initState(); _load(); }
  void _load() => _events = context.read<OwnerSettingsRepository>().fetchAuditEvents();

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(appBar: OwnerAppBar(title: strings.text('auditAndActivity')), body: ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 20), children: [
      Text(strings.text('readOnlySensitiveChanges'), style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 12),
      FutureBuilder<List<Map<String, Object?>>>(future: _events, builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) return const Card(child: ListTile(leading: CircularProgressIndicator(), title: Text('Loading audit history')));
        if (snapshot.hasError) return Card(child: ListTile(title: Text(strings.text('auditLoadFailed')), trailing: IconButton(onPressed: () => setState(() { _load(); }), icon: const Icon(Icons.refresh))));
        final events = snapshot.data ?? const [];
        if (events.isEmpty) return Card(child: ListTile(title: Text(strings.text('noAuditEvents'))));
        return Column(children: [for (final event in events) Card(child: ListTile(
          title: Text(event['action']?.toString() ?? ''),
          subtitle: Text('${event['record_type'] ?? ''} · ${event['occurred_at'] ?? ''}'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: (_) => AuditEventDetailPage(title: event['action']?.toString() ?? '', detail: '${event['record_type'] ?? ''} · ${event['record_id'] ?? ''}', safeBefore: event['safe_before'], safeAfter: event['safe_after']))),
        ))]);
      }),
    ]));
  }
}
