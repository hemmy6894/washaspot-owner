import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/owner_app_bar.dart';

class AuditEventDetailPage extends StatelessWidget {
  const AuditEventDetailPage({super.key, required this.title, required this.detail, this.safeBefore, this.safeAfter});
  final String title;
  final String detail;
  final Object? safeBefore;
  final Object? safeAfter;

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
            const SizedBox(height: 14),
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 10),
            Text(detail),
            if (safeBefore != null) ...[
              const SizedBox(height: 14),
              Text(strings.text('before'), style: Theme.of(context).textTheme.titleSmall),
              SelectableText(const JsonEncoder.withIndent('  ').convert(safeBefore)),
            ],
            if (safeAfter != null) ...[
              const SizedBox(height: 14),
              Text(strings.text('after'), style: Theme.of(context).textTheme.titleSmall),
              SelectableText(const JsonEncoder.withIndent('  ').convert(safeAfter)),
            ],
            const SizedBox(height: 14),
            NoticeCard(title: strings.text('readOnly'), message: strings.text('sensitiveDataNotShown'), color: Theme.of(context).colorScheme.primary, surface: Theme.of(context).colorScheme.surfaceContainerHighest),
          ],
        ),
      ),
    );
  }
}
