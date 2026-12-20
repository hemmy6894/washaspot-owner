import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../app/washaspot_theme.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/primary_button.dart';

class PaymentDetailPage extends StatefulWidget {
  const PaymentDetailPage({super.key, required this.orderId, required this.amount, required this.isConfirmed});
  final String orderId;
  final String amount;
  final bool isConfirmed;

  @override
  State<PaymentDetailPage> createState() => _PaymentDetailPageState();
}

class _PaymentDetailPageState extends State<PaymentDetailPage> {
  bool _checked = false;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final isConfirmed = widget.isConfirmed || _checked;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: OwnerAppBar(title: widget.orderId),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${strings.text('siteMikocheni')} · ${strings.text('twelveHourPass')}', style: theme.textTheme.bodySmall),
              const SizedBox(height: 18),
              NoticeCard(
                title: isConfirmed ? strings.text('confirmed') : strings.text('pendingProviderConfirmation'),
                message: '${widget.amount} · ${strings.text('mobileMoney')}',
                color: isConfirmed ? context.ownerColors.success : context.ownerColors.warning,
                surface: isConfirmed ? context.ownerColors.successSurface : context.ownerColors.warningSurface,
              ),
              const SizedBox(height: 12),
              Text(strings.text('refundStatus'), style: theme.textTheme.labelLarge),
              Text(strings.text('noConfirmedRefund'), style: theme.textTheme.bodySmall),
              const Spacer(),
              PrimaryButton(label: isConfirmed ? strings.text('backToPayments') : strings.text('checkPaymentStatus'), onPressed: () { if (isConfirmed) { Navigator.of(context).pop(); } else { setState(() => _checked = true); } }),
              Center(child: TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(strings.text('backToPayments')))),
            ],
          ),
        ),
      ),
    );
  }
}
