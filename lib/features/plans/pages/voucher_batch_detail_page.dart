import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../app/washaspot_theme.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/primary_button.dart';

class VoucherBatchDetailPage extends StatelessWidget {
  const VoucherBatchDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: OwnerAppBar(title: strings.text('weekdayBatch')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('VB-001 · ${strings.text('siteMikocheni')} · ${strings.text('twelveHourPass')}', style: theme.textTheme.bodySmall),
              const SizedBox(height: 16),
              NoticeCard(title: strings.text('batchReady'), message: strings.text('batchSummary'), color: context.ownerColors.success, surface: context.ownerColors.successSurface, icon: Icons.check_circle_outline_rounded),
              const SizedBox(height: 12),
              Text(strings.text('batchCreatedOnce'), style: theme.textTheme.bodyMedium),
              const Spacer(),
              PrimaryButton(label: strings.text('printOrExportBatch'), onPressed: () => _showPrintSheet(context, strings)),
              const SizedBox(height: 7),
              OutlinedButton(onPressed: () => _showRevokeSheet(context, strings), child: Text(strings.text('reviewRevokeUnused'))),
              Center(child: TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(strings.text('backToVoucherBatches')))),
            ],
          ),
        ),
      ),
    );
  }

  void _showPrintSheet(BuildContext context, AppStrings strings) {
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
              Text(strings.text('printOrExport'), style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(strings.text('printWillNotGenerateAgain')),
              const SizedBox(height: 12),
              const Center(child: Icon(Icons.qr_code_2_rounded, size: 90)),
              Text(strings.text('demoOnly'), textAlign: TextAlign.center),
              Text(strings.text('notRedeemable'), textAlign: TextAlign.center),
              const SizedBox(height: 12),
              PrimaryButton(label: strings.text('downloadPrintablePdf'), onPressed: () => Navigator.of(context).pop()),
            ],
          ),
        ),
      ),
    );
  }

  void _showRevokeSheet(BuildContext context, AppStrings strings) {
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
              Text(strings.text('revokeUnusedCodesQuestion'), style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 10),
              NoticeCard(title: '69 ${strings.text('unusedVouchersAffected')}', message: strings.text('redeemedNotIncluded'), color: context.ownerColors.warning, surface: context.ownerColors.warningSurface, icon: Icons.warning_amber_rounded),
              const SizedBox(height: 12),
              PrimaryButton(label: strings.text('confirmRevocation'), onPressed: () => Navigator.of(context).pop()),
              Center(child: TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(strings.text('keepVoucherCodes')))),
            ],
          ),
        ),
      ),
    );
  }
}
