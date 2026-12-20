import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/owner_app_bar.dart';

class ActiveCustomersPage extends StatelessWidget {
  const ActiveCustomersPage({super.key, required this.router});

  final RouterSummary router;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final customers = [
      ('Guest #104', 'Online payment', '12-hour pass', '08:15 EAT'),
      ('Guest #118', 'Voucher', '24-hour pass', '08:44 EAT'),
      ('Guest #121', 'Online payment', '12-hour pass', '09:05 EAT'),
      ('Guest #124', 'Voucher', '24-hour pass', '09:12 EAT'),
    ];
    return Scaffold(
      appBar: OwnerAppBar(title: strings.text('activeCustomers')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
        children: [
          Text('${router.name} · ${strings.text('updatedOneMinute')}', style: theme.textTheme.bodySmall),
          const SizedBox(height: 14),
          Row(children: [Text(strings.text('siteMikocheni')), const Spacer(), Text(strings.text('today'))]),
          const SizedBox(height: 10),
          for (final customer in customers)
            Card(
              child: ListTile(
                title: Text(customer.$1),
                subtitle: Text('${customer.$2} · ${customer.$3}'),
                trailing: Text(customer.$4, style: theme.textTheme.labelSmall),
                onTap: () => _showSession(context, strings, customer.$1, customer.$3, customer.$2),
              ),
            ),
          const SizedBox(height: 8),
          Text(strings.text('sessionsReadOnly'), style: theme.textTheme.bodySmall, textAlign: TextAlign.center),
        ],
      ),
    );
  }

  void _showSession(BuildContext context, AppStrings strings, String guest, String pass, String accessMethod) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$guest · ${strings.text('sessionDetail')}', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 14),
              Text(strings.text('activeSession')),
              Text('$pass · ${strings.text('endsAtNoon')}'),
              const SizedBox(height: 12),
              Text(strings.text('accessMethod')),
              Text(accessMethod),
              const SizedBox(height: 12),
              Text(strings.text('noSessionManagement'), style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
