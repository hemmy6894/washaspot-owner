import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../app/washaspot_theme.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/secondary_text_button.dart';

enum RenewalPreviewStatus { form, pending, failed, confirmed }

class RenewalPaymentSheet extends StatefulWidget {
  const RenewalPaymentSheet({super.key});

  @override
  State<RenewalPaymentSheet> createState() => _RenewalPaymentSheetState();
}

class _RenewalPaymentSheetState extends State<RenewalPaymentSheet> {
  final _phoneController = TextEditingController();
  RenewalPreviewStatus _status = RenewalPreviewStatus.form;

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final amount = strings.text('subscriptionAmount');
    final title = switch (_status) {
      RenewalPreviewStatus.form => strings.text('renewSubscription'),
      RenewalPreviewStatus.pending => strings.text('paymentPending'),
      RenewalPreviewStatus.failed => strings.text('renewalFailed'),
      RenewalPreviewStatus.confirmed => strings.text('renewalConfirmed'),
    };
    final stateNotice = switch (_status) {
      RenewalPreviewStatus.pending => NoticeCard(
          title: title,
          message: strings.text('renewalPendingMessage'),
          color: context.ownerColors.warning,
          surface: context.ownerColors.warningSurface,
          icon: Icons.hourglass_top_rounded,
        ),
      RenewalPreviewStatus.failed => NoticeCard(
          title: title,
          message: strings.text('renewalFailedMessage'),
          color: context.ownerColors.danger,
          surface: context.ownerColors.dangerSurface,
          icon: Icons.error_outline_rounded,
        ),
      RenewalPreviewStatus.confirmed => NoticeCard(
          title: title,
          message: strings.text('renewalConfirmedMessage'),
          color: context.ownerColors.success,
          surface: context.ownerColors.successSurface,
          icon: Icons.check_circle_outline_rounded,
        ),
      RenewalPreviewStatus.form => const SizedBox.shrink(),
    };

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.88,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 17, 20, 8),
              child: Row(
                children: [
                  Expanded(child: Text(title, style: theme.textTheme.titleLarge)),
                  IconButton(
                    tooltip: strings.text('close'),
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 3, 20, 18),
                children: [
                  Text(strings.text('businessSubscription'), style: theme.textTheme.bodySmall),
                  const SizedBox(height: 16),
                  if (_status == RenewalPreviewStatus.form) ...[
                    NoticeCard(
                      title: strings.text('managementLocked'),
                      message: strings.text('stillDashboard'),
                      color: context.ownerColors.warning,
                      surface: context.ownerColors.warningSurface,
                      icon: Icons.lock_outline_rounded,
                    ),
                    const SizedBox(height: 11),
                    NoticeCard(
                      title: strings.text('amountDueToday', {'amount': amount}),
                      message: strings.text('thisMonthFee'),
                      color: theme.colorScheme.onSurface,
                      surface: theme.colorScheme.surfaceContainerHighest,
                    ),
                    const SizedBox(height: 16),
                    Text(strings.text('phoneNumber'), style: theme.textTheme.labelLarge),
                    const SizedBox(height: 7),
                    TextField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(hintText: strings.text('phoneHint')),
                    ),
                    const SizedBox(height: 12),
                    NoticeCard(
                      title: strings.text('whatHappensNext'),
                      message: strings.text('approvePrompt'),
                      color: theme.colorScheme.onSurface,
                      surface: theme.colorScheme.surfaceContainerHighest,
                    ),
                  ] else ...[
                    stateNotice,
                    const SizedBox(height: 12),
                    NoticeCard(
                      title: strings.text('accessLocked'),
                      message: strings.text('stillDashboard'),
                      color: theme.colorScheme.onSurface,
                      surface: theme.colorScheme.surfaceContainerHighest,
                    ),
                    if (_status == RenewalPreviewStatus.pending) ...[
                      const SizedBox(height: 18),
                      Text(strings.text('previewPaymentOutcomes'), style: theme.textTheme.labelLarge),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          OutlinedButton(
                            onPressed: () => setState(() => _status = RenewalPreviewStatus.failed),
                            child: Text(strings.text('previewFailed')),
                          ),
                          OutlinedButton(
                            onPressed: () => setState(() => _status = RenewalPreviewStatus.confirmed),
                            child: Text(strings.text('previewConfirmed')),
                          ),
                        ],
                      ),
                    ],
                  ],
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 9),
              decoration: BoxDecoration(border: Border(top: BorderSide(color: theme.colorScheme.outline))),
              child: Column(
                children: [
                  PrimaryButton(
                    label: _status == RenewalPreviewStatus.form
                        ? strings.text('requestPayment', {'amount': amount})
                        : _status == RenewalPreviewStatus.failed
                            ? strings.text('tryAgain')
                            : _status == RenewalPreviewStatus.confirmed
                                ? strings.text('done')
                                : strings.text('paymentPending'),
                    enabled: _status == RenewalPreviewStatus.form || _status == RenewalPreviewStatus.failed,
                    onPressed: () => setState(() => _status = RenewalPreviewStatus.pending),
                  ),
                  const SizedBox(height: 4),
                  SecondaryTextButton(
                    label: strings.text('backToDashboard'),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  Text(strings.text('noPaymentSent'), style: theme.textTheme.labelSmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
