import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import 'payment_detail_page.dart';

class GuestPaymentActivityPage extends StatefulWidget {
  const GuestPaymentActivityPage({super.key});

  @override
  State<GuestPaymentActivityPage> createState() => _GuestPaymentActivityPageState();
}

class _GuestPaymentActivityPageState extends State<GuestPaymentActivityPage> {
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final orders = [
      ('Order 104', 'TZS 2,000', 'Pending · Not counted as a sale', false),
      ('Order 105', 'TZS 3,000', 'Confirmed · Counted as a sale', true),
    ].where((order) => _filter == 'all' || (_filter == 'confirmed') == order.$4).toList();
    return Scaffold(
      appBar: OwnerAppBar(title: strings.text('paymentActivity')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
        children: [
          Text('${strings.text('allSites')} · ${strings.text('today')}', style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 12),
          SegmentedButton<String>(
            segments: [
              ButtonSegment(value: 'all', label: Text(strings.text('all'))),
              ButtonSegment(value: 'confirmed', label: Text(strings.text('confirmed'))),
              ButtonSegment(value: 'pending', label: Text(strings.text('pending'))),
            ],
            selected: {_filter},
            onSelectionChanged: (value) => setState(() => _filter = value.first),
          ),
          const SizedBox(height: 12),
          for (final order in orders)
            Card(
              child: ListTile(
                title: Text('${order.$1} · ${order.$2}'),
                subtitle: Text(order.$3),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: (_) => PaymentDetailPage(orderId: order.$1, amount: order.$2, isConfirmed: order.$4))),
              ),
            ),
        ],
      ),
    );
  }
}
