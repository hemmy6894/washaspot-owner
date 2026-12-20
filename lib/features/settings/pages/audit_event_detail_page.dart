import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/owner_app_bar.dart';

class AuditEventDetailPage extends StatelessWidget {
  const AuditEventDetailPage({super.key, required this.title, required this.detail});
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      appBar: OwnerAppBar(title: strings.text('auditEvent')),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${strings.text('today')} · 09:03 EAT'),
            const SizedBox(height: 14),
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 10),
            Text(detail),
            const SizedBox(height: 14),
            NoticeCard(title: strings.text('outcome'), message: '${strings.text('verified')}: ${strings.text('sensitiveDataNotShown')}', color: Theme.of(context).colorScheme.primary, surface: Theme.of(context).colorScheme.surfaceContainerHighest),
          ],
        ),
      ),
    );
  }
}
