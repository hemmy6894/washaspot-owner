import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../../app/app_controller.dart';
import '../../../app/app_strings.dart';
import '../../../app/washaspot_theme.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/secondary_text_button.dart';
import '../../../shared/formatters/owner_day_month.dart';
import '../renewal_attempt_store.dart';

class RenewalPaymentSheet extends StatefulWidget {
  const RenewalPaymentSheet({super.key});

  @override
  State<RenewalPaymentSheet> createState() => _RenewalPaymentSheetState();
}

class _RenewalPaymentSheetState extends State<RenewalPaymentSheet> {
  final _phoneController = TextEditingController();
  late Future<RenewalPreview> _previewFuture;
  RenewalPreview? _preview;
  RenewalStatus? _renewal;
  String? _errorMessageKey;
  bool _isSubmitting = false;
  bool _isCheckingStatus = false;
  bool _blockedByExistingAttempt = false;
  String _idempotencyKey = _newKey();
  final _attemptStore = const RenewalAttemptStore();

  static String _newKey() =>
      'owner-renewal-${DateTime.now().microsecondsSinceEpoch}';

  @override
  void initState() {
    super.initState();
    _loadPreview();
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  void _loadPreview() {
    _previewFuture = _fetchPreviewAndResume();
  }

  String? get _ownerKey {
    final owner = context.read<AppController>().owner;
    return owner?.ownerId ?? owner?.email;
  }

  Future<RenewalPreview> _fetchPreviewAndResume() async {
    final repository = context.read<SubscriptionRepository>();
    final ownerKey = _ownerKey;
    final preview = await repository.fetchRenewalPreview();
    final serverRenewalId = preview.pendingRenewalId;
    if (ownerKey != null) {
      final saved = await _attemptStore.read(ownerKey, preview.invoiceId);
      if (mounted) {
        if (saved != null) _idempotencyKey = saved.idempotencyKey;
        _blockedByExistingAttempt =
            saved?.blocked == true &&
            serverRenewalId == null &&
            preview.invoiceStatus != 'FAILED';
        if (saved?.blocked == true && preview.invoiceStatus == 'FAILED') {
          await _attemptStore.clear(ownerKey, preview.invoiceId);
          _idempotencyKey = _newKey();
        }
        final renewalId = serverRenewalId ?? saved?.renewalId;
        if (renewalId != null && renewalId.isNotEmpty) {
          _blockedByExistingAttempt = false;
          // Keep the request blocked even if this status read fails.
          _renewal = RenewalStatus(
            renewalId: renewalId,
            invoiceId: preview.invoiceId,
            paymentStatus: 'RECONCILIATION_REQUIRED',
            entitlementStatus: preview.entitlementStatus,
          );
          try {
            final renewal = await repository.fetchRenewalStatus(renewalId);
            if (mounted) {
              _renewal = renewal;
              if (renewal.paymentStatus == 'CONFIRMED' ||
                  renewal.paymentStatus == 'FAILED') {
                await _attemptStore.clear(ownerKey, preview.invoiceId);
              } else if (serverRenewalId != null &&
                  saved?.renewalId != serverRenewalId) {
                await _attemptStore.write(
                  ownerKey,
                  preview.invoiceId,
                  RenewalAttemptRecord(
                    idempotencyKey: _idempotencyKey,
                    renewalId: serverRenewalId,
                  ),
                );
              }
            }
          } on OwnerRepositoryException catch (error) {
            if (mounted) _errorMessageKey = error.messageKey;
          }
        }
      }
    }
    if (mounted) setState(() => _preview = preview);
    return preview;
  }

  Future<void> _submit() async {
    final preview = _preview;
    if (preview == null || _phoneController.text.trim().isEmpty) {
      setState(() => _errorMessageKey = 'phoneRequired');
      return;
    }
    if (_renewal?.paymentStatus == 'FAILED') {
      _idempotencyKey = _newKey();
    }
    final ownerKey = _ownerKey;
    final repository = context.read<SubscriptionRepository>();
    setState(() {
      _isSubmitting = true;
      _errorMessageKey = null;
    });
    try {
      if (ownerKey != null) {
        await _attemptStore.write(
          ownerKey,
          preview.invoiceId,
          RenewalAttemptRecord(idempotencyKey: _idempotencyKey),
        );
      }
      final renewal = await repository.requestRenewal(
        invoiceId: preview.invoiceId,
        phone: _phoneController.text.trim(),
        idempotencyKey: _idempotencyKey,
      );
      if (ownerKey != null) {
        if (renewal.paymentStatus == 'CONFIRMED' ||
            renewal.paymentStatus == 'FAILED') {
          await _attemptStore.clear(ownerKey, preview.invoiceId);
        } else {
          await _attemptStore.write(
            ownerKey,
            preview.invoiceId,
            RenewalAttemptRecord(
              idempotencyKey: _idempotencyKey,
              renewalId: renewal.renewalId,
            ),
          );
        }
      }
      if (mounted) {
        setState(() => _renewal = renewal);
      }
    } on OwnerRepositoryException catch (error) {
      if (error.apiCode == 'RENEWAL_ALREADY_PENDING') {
        if (ownerKey != null) {
          await _attemptStore.write(
            ownerKey,
            preview.invoiceId,
            RenewalAttemptRecord(
              idempotencyKey: _idempotencyKey,
              blocked: true,
            ),
          );
        }
        if (mounted) setState(() => _blockedByExistingAttempt = true);
      }
      if (mounted) {
        setState(() => _errorMessageKey = error.messageKey);
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _checkStatus() async {
    final renewalId = _renewal?.renewalId;
    if (renewalId == null || renewalId.isEmpty) {
      return;
    }
    setState(() {
      _isCheckingStatus = true;
      _errorMessageKey = null;
    });
    final ownerKey = _ownerKey;
    final repository = context.read<SubscriptionRepository>();
    try {
      final renewal = await repository.fetchRenewalStatus(renewalId);
      if (ownerKey != null &&
          (renewal.paymentStatus == 'CONFIRMED' ||
              renewal.paymentStatus == 'FAILED')) {
        await _attemptStore.clear(ownerKey, renewal.invoiceId);
      }
      if (mounted) {
        setState(() => _renewal = renewal);
      }
    } on OwnerRepositoryException catch (error) {
      if (mounted) {
        setState(() => _errorMessageKey = error.messageKey);
      }
    } finally {
      if (mounted) {
        setState(() => _isCheckingStatus = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final renewal = _renewal;
    final paymentStatus = renewal?.paymentStatus;
    final confirmed =
        paymentStatus == 'CONFIRMED' && renewal?.entitlementStatus == 'ACTIVE';
    final failed = paymentStatus == 'FAILED';
    final waiting =
        paymentStatus == 'PENDING' ||
        paymentStatus == 'INITIATING' ||
        paymentStatus == 'RECONCILIATION_REQUIRED' ||
        (paymentStatus == 'CONFIRMED' && !confirmed);
    final title = confirmed
        ? strings.text('renewalConfirmed')
        : failed
        ? strings.text('renewalFailed')
        : waiting
        ? strings.text('paymentPending')
        : strings.text('renewSubscription');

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
                  Expanded(
                    child: Text(title, style: theme.textTheme.titleLarge),
                  ),
                  IconButton(
                    tooltip: strings.text('close'),
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: FutureBuilder<RenewalPreview>(
                future: _previewFuture,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    final error = snapshot.error;
                    final messageKey = error is OwnerRepositoryException
                        ? error.messageKey
                        : 'apiRequestFailed';
                    return _SheetState(
                      message: strings.text(messageKey),
                      action: TextButton(
                        onPressed: () => setState(_loadPreview),
                        child: Text(strings.text('retry')),
                      ),
                    );
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final preview = snapshot.data!;
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(20, 3, 20, 18),
                    children: [
                      Text(
                        strings.businessSubscriptionLabel(context),
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 16),
                      if (_blockedByExistingAttempt) ...[
                        NoticeCard(
                          title: strings.text('paymentUnverified'),
                          message: strings.text('renewalAlreadyPending'),
                          color: context.ownerColors.warning,
                          surface: context.ownerColors.warningSurface,
                          icon: Icons.hourglass_top_rounded,
                        ),
                      ] else if (renewal == null) ...[
                        NoticeCard(
                          title: strings.text('managementLocked'),
                          message: strings.text('stillDashboard'),
                          color: context.ownerColors.warning,
                          surface: context.ownerColors.warningSurface,
                          showAccentBar: true,
                        ),
                        const SizedBox(height: 12),
                        NoticeCard(
                          title: strings.text('amountDueToday', {
                            'amount':
                                '${preview.currency} ${NumberFormat.decimalPattern('en').format(preview.amount)}',
                          }),
                          message: strings.text('thisMonthFee'),
                          color: theme.colorScheme.onSurface,
                          surface: theme.colorScheme.surface,
                          borderColor: theme.colorScheme.outline,
                          icon: null,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          strings.text('phoneNumber'),
                          style: theme.textTheme.labelLarge,
                        ),
                        const SizedBox(height: 7),
                        TextField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: strings.text('phoneHint'),
                          ),
                        ),
                        const SizedBox(height: 12),
                        NoticeCard(
                          title: strings.text('whatHappensNext'),
                          message: strings.text('approvePrompt'),
                          color: theme.colorScheme.onSurface,
                          surface: theme.colorScheme.surface,
                          borderColor: theme.colorScheme.outline,
                          icon: null,
                        ),
                      ] else ...[
                        _renewalNotice(
                          strings: strings,
                          theme: theme,
                          paymentStatus: confirmed
                              ? 'CONFIRMED'
                              : paymentStatus == 'CONFIRMED'
                              ? 'RECONCILIATION_REQUIRED'
                              : paymentStatus!,
                          providerStatus: renewal.providerStatus,
                        ),
                        const SizedBox(height: 12),
                        NoticeCard(
                          title: confirmed && renewal.validUntil != null
                              ? strings.text('nextRenewal', {
                                  'date': ownerDayMonth(
                                    strings,
                                    renewal.validUntil!.toLocal(),
                                  ),
                                })
                              : strings.text(
                                  confirmed ? 'accessRestored' : 'accessLocked',
                                ),
                          message: confirmed
                              ? strings.text('accessRestoredDescription')
                              : strings.text('stillDashboard'),
                          color: theme.colorScheme.onSurface,
                          surface: theme.colorScheme.surface,
                          borderColor: theme.colorScheme.outline,
                          icon: null,
                        ),
                        if (failed) ...[
                          const SizedBox(height: 16),
                          Text(
                            strings.text('phoneNumber'),
                            style: theme.textTheme.labelLarge,
                          ),
                          const SizedBox(height: 7),
                          TextField(
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              hintText: strings.text('phoneHint'),
                            ),
                          ),
                        ],
                      ],
                      if (_errorMessageKey case final errorKey?) ...[
                        const SizedBox(height: 12),
                        Text(
                          strings.text(errorKey),
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 9),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: theme.colorScheme.outline),
                ),
              ),
              child: Column(
                children: [
                  if (renewal == null && !_blockedByExistingAttempt)
                    PrimaryButton(
                      label: strings.text('requestPayment', {
                        'amount': _preview == null
                            ? strings.text('loading')
                            : '${_preview!.currency} ${NumberFormat.decimalPattern('en').format(_preview!.amount)}',
                      }),
                      enabled:
                          !_isSubmitting &&
                          _preview != null &&
                          _phoneController.text.trim().isNotEmpty,
                      isLoading: _isSubmitting,
                      onPressed: _submit,
                    )
                  else if (_blockedByExistingAttempt)
                    PrimaryButton(
                      label: strings.text('checkPaymentStatus'),
                      onPressed: () => setState(_loadPreview),
                    )
                  else if (confirmed)
                    PrimaryButton(
                      label: strings.text('done'),
                      onPressed: () => Navigator.of(context).pop(true),
                    )
                  else if (failed)
                    PrimaryButton(
                      label: strings.text('tryAgain'),
                      enabled:
                          !_isSubmitting &&
                          _phoneController.text.trim().isNotEmpty,
                      isLoading: _isSubmitting,
                      onPressed: _submit,
                    )
                  else
                    PrimaryButton(
                      label: strings.text('checkPaymentStatus'),
                      enabled: !_isCheckingStatus,
                      isLoading: _isCheckingStatus,
                      onPressed: _checkStatus,
                    ),
                  const SizedBox(height: 4),
                  SecondaryTextButton(
                    label: strings.text('backToDashboard'),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  if (renewal == null && !_blockedByExistingAttempt)
                    Text(
                      strings.text('paymentNoSuccessUntilConfirmed'),
                      style: theme.textTheme.labelSmall,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _renewalNotice({
    required AppStrings strings,
    required ThemeData theme,
    required String paymentStatus,
    required String? providerStatus,
  }) {
    if (paymentStatus == 'CONFIRMED') {
      return NoticeCard(
        title: strings.text('renewalConfirmed'),
        message: strings.text('renewalConfirmedMessage'),
        color: context.ownerColors.success,
        surface: context.ownerColors.successSurface,
        showAccentBar: true,
      );
    }
    if (paymentStatus == 'FAILED') {
      return NoticeCard(
        title: strings.text('renewalFailed'),
        message: strings.text('renewalFailedMessage'),
        color: context.ownerColors.danger,
        surface: context.ownerColors.dangerSurface,
        showAccentBar: true,
      );
    }
    return NoticeCard(
      title: paymentStatus == 'RECONCILIATION_REQUIRED'
          ? strings.text('paymentUnverified')
          : strings.text('paymentPending'),
      message: providerStatus == null
          ? strings.text('renewalPendingMessage')
          : strings.text('providerStatus', {'status': providerStatus}),
      color: context.ownerColors.warning,
      surface: context.ownerColors.warningSurface,
      showAccentBar: true,
    );
  }
}

class _SheetState extends StatelessWidget {
  const _SheetState({required this.message, required this.action});

  final String message;
  final Widget action;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [Text(message), const SizedBox(height: 12), action],
    ),
  );
}
