import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import 'audit_event_detail_page.dart';

class AuditActivityPage extends StatelessWidget {
  const AuditActivityPage({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      appBar: OwnerAppBar(title: strings.text('auditAndActivity')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
        children: [
          Text(strings.text('readOnlySensitiveChanges'), style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 12),
          _AuditTile(title: strings.text('guestWifiPaused'), detail: '${strings.text('routerOne')} · ${strings.text('authorizedOwner')} · 9:03 EAT'),
          _AuditTile(title: strings.text('bandwidthProfileSaved'), detail: '${strings.text('siteMikocheni')} · ${strings.text('networkOperator')} · 8:12 EAT'),
          const SizedBox(height: 14),
          Text(strings.text('filter'), style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          TextField(decoration: InputDecoration(hintText: strings.text('auditFilterHint'))),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(strings.text('auditExportPrepared'))),
            ),
            icon: const Icon(Icons.download_outlined),
            label: Text(strings.text('exportPermittedRecords')),
          ),
        ],
      ),
    );
  }
}

class _AuditTile extends StatelessWidget {
  const _AuditTile({required this.title, required this.detail});
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          title: Text(title),
          subtitle: Text(detail),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: (_) => AuditEventDetailPage(title: title, detail: detail))),
        ),
      );
}
