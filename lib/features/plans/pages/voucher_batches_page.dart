import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../app/washaspot_theme.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/primary_button.dart';
import 'voucher_batch_detail_page.dart';

class VoucherBatchesPage extends StatelessWidget {
  const VoucherBatchesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(strings.text('voucherBatches'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
        children: [
          Text(strings.text('issueAndTrackCodes'), style: theme.textTheme.bodySmall),
          const SizedBox(height: 13),
          Card(
            child: ListTile(
              title: Text(strings.text('weekdayBatch')),
              subtitle: Text(strings.text('weekdayBatchSummary')),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: (_) => const VoucherBatchDetailPage())),
            ),
          ),
          const SizedBox(height: 14),
          Text(strings.text('newBatchQuantity'), style: theme.textTheme.titleSmall),
          const SizedBox(height: 9),
          Card(child: ListTile(leading: const Icon(Icons.confirmation_number_outlined), title: Text('100 ${strings.text('vouchers')}'))),
          const SizedBox(height: 9),
          Card(child: ListTile(leading: const Icon(Icons.place_outlined), title: Text('${strings.text('siteMikocheni')} · ${strings.text('twelveHourPass')} · ${strings.text('printable')}'))),
          const SizedBox(height: 14),
          NoticeCard(title: strings.text('fixtureMode'), message: strings.text('batchNotice'), color: context.ownerColors.warning, surface: context.ownerColors.warningSurface, icon: Icons.info_outline_rounded),
          const SizedBox(height: 16),
          PrimaryButton(
            label: strings.text('reviewAndGenerate'),
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              showDragHandle: true,
              builder: (_) => const _NewBatchSheet(),
            ),
          ),
          Center(child: TextButton(onPressed: () => Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: (_) => const VoucherBatchDetailPage())), child: Text(strings.text('openExistingBatch')))),
        ],
      ),
    );
  }
}

enum _BatchState { draft, preview, pending, failed, generated }

class _NewBatchSheet extends StatefulWidget {
  const _NewBatchSheet();

  @override
  State<_NewBatchSheet> createState() => _NewBatchSheetState();
}

class _NewBatchSheetState extends State<_NewBatchSheet> {
  _BatchState _state = _BatchState.draft;
  int _quantity = 100;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final title = switch (_state) {
      _BatchState.draft => strings.text('newBatch'),
      _BatchState.preview => strings.text('previewVoucher'),
      _BatchState.pending => strings.text('generatingVouchers'),
      _BatchState.failed => strings.text('batchNotCreated'),
      _BatchState.generated => strings.text('voucherGeneration'),
    };
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.82,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 2, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleLarge),
              const SizedBox(height: 4),
              Text('${strings.text('siteMikocheni')} · ${strings.text('twelveHourPass')}', style: theme.textTheme.bodySmall),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.only(top: 16),
                  children: switch (_state) {
                    _BatchState.draft => [
                        Text(strings.text('newBatchQuantity'), style: theme.textTheme.labelLarge),
                        const SizedBox(height: 7),
                        Row(children: [IconButton(onPressed: _quantity > 1 ? () => setState(() => _quantity--) : null, icon: const Icon(Icons.remove_rounded)), Text('$_quantity ${strings.text('vouchers')}'), IconButton(onPressed: () => setState(() => _quantity++), icon: const Icon(Icons.add_rounded))]),
                        const SizedBox(height: 16),
                        Text(strings.text('sitePlanLayout'), style: theme.textTheme.labelLarge),
                        const SizedBox(height: 6),
                        Text('${strings.text('siteMikocheni')} · ${strings.text('twelveHourPass')} · ${strings.text('printable')}'),
                      ],
                    _BatchState.preview => [
                        Center(child: Container(width: 160, height: 160, alignment: Alignment.center, decoration: BoxDecoration(border: Border.all(color: theme.colorScheme.outline), borderRadius: BorderRadius.circular(16)), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [const Icon(Icons.qr_code_2_rounded, size: 65), Text(strings.text('demoOnly'), style: theme.textTheme.labelSmall), Text(strings.text('notRedeemable'), style: theme.textTheme.labelSmall)]))),
                        const SizedBox(height: 17),
                        Text(strings.text('printLayout'), style: theme.textTheme.labelLarge),
                        Text(strings.text('a4SixCards')),
                      ],
                    _BatchState.pending => [
                        NoticeCard(title: strings.text('waitingConfirmation'), message: strings.text('batchMayStillProcess'), color: context.ownerColors.warning, surface: context.ownerColors.warningSurface, icon: Icons.hourglass_top_rounded),
                        const SizedBox(height: 16),
                        Text(strings.text('previewBatchResults'), style: theme.textTheme.labelLarge),
                        const SizedBox(height: 8),
                        OutlinedButton(onPressed: () => setState(() => _state = _BatchState.generated), child: Text(strings.text('showCreated'))),
                        OutlinedButton(onPressed: () => setState(() => _state = _BatchState.failed), child: Text(strings.text('showFailed'))),
                      ],
                    _BatchState.failed => [
                        NoticeCard(title: strings.text('generationFailed'), message: strings.text('safeRetryDraftHint'), color: context.ownerColors.danger, surface: context.ownerColors.dangerSurface, icon: Icons.error_outline_rounded),
                      ],
                    _BatchState.generated => [
                        NoticeCard(title: strings.text('batchReady'), message: strings.text('batchCreatedOnce'), color: context.ownerColors.success, surface: context.ownerColors.successSurface, icon: Icons.check_circle_outline_rounded),
                        const SizedBox(height: 12),
                        Text('VB-001 · $_quantity ${strings.text('vouchers')}'),
                      ],
                  },
                ),
              ),
              PrimaryButton(
                label: switch (_state) {
                  _BatchState.draft => strings.text('reviewBatch'),
                  _BatchState.preview => '${strings.text('generate')} $_quantity ${strings.text('vouchers')}',
                  _BatchState.pending => strings.text('checkBatchStatus'),
                  _BatchState.failed => strings.text('reviewVoucherDraft'),
                  _BatchState.generated => strings.text('openExistingBatch'),
                },
                onPressed: () {
                  if (_state == _BatchState.draft) {
                    setState(() => _state = _BatchState.preview);
                  } else if (_state == _BatchState.preview) {
                    setState(() => _state = _BatchState.pending);
                  } else if (_state == _BatchState.failed) {
                    setState(() => _state = _BatchState.draft);
                  } else if (_state == _BatchState.generated) {
                    Navigator.of(context).pop();
                  }
                },
              ),
              Center(child: TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(strings.text('backToVoucherBatches')))),
            ],
          ),
        ),
      ),
    );
  }
}
