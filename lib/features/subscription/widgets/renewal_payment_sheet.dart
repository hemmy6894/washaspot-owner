import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_controller.dart';
import '../../../core/data/owner_repositories.dart';
import '../billing_layout.dart';
import '../renewal_attempt_store.dart';

class RenewalPaymentSheet extends StatefulWidget {
  const RenewalPaymentSheet({super.key, this.invoice});
  final OwnerInvoice? invoice;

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

  void _reloadPreview() => setState(_loadPreview);
  void _editPhone() => setState(() => _errorMessageKey = null);
  void _loadPreview() {
    _errorMessageKey = null;
    _preview = null;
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
    if (!mounted) return preview;
    final selected = widget.invoice;
    if (selected != null &&
        (selected.invoiceId != preview.invoiceId ||
            selected.amount != preview.amount ||
            selected.currency != preview.currency)) {
      throw const OwnerRepositoryException(
        'paymentUnverified',
        apiCode: 'INVOICE_CHANGED',
      );
    }
    if (preview.invoiceId.isEmpty ||
        preview.amount <= 0 ||
        preview.currency != 'TZS' ||
        preview.provider != 'PALMPESA' ||
        preview.paymentMethod != 'MOBILE_MONEY' ||
        !const {
          'PENDING',
          'UNPAID',
          'FAILED',
          'RECONCILIATION_REQUIRED',
        }.contains(preview.invoiceStatus)) {
      throw const OwnerRepositoryException('paymentUnverified');
    }
    final serverRenewalId = preview.pendingRenewalId;
    if (ownerKey != null) {
      final saved = await _attemptStore.read(ownerKey, preview.invoiceId);
      if (mounted) {
        if (saved != null) _idempotencyKey = saved.idempotencyKey;
        _blockedByExistingAttempt =
            (saved?.blocked == true ||
                preview.invoiceStatus == 'RECONCILIATION_REQUIRED') &&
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
            _validate(renewal, preview.invoiceId, renewalId);
            if (mounted) {
              _applyStatus(renewal);
              if (renewal.resolved) {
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

  void _applyStatus(RenewalStatus renewal) {
    final refresh = renewal.activated && _renewal?.activated != true;
    setState(() => _renewal = renewal);
    // A swipe can dismiss the sheet without a result. Only the subsequent
    // dashboard read can unlock management for the signed-in owner.
    if (refresh) context.read<AppController>().refreshHomeAfterPayment();
  }

  void _validate(RenewalStatus status, String invoiceId, [String? renewalId]) {
    if (status.invoiceId != invoiceId ||
        status.renewalId.isEmpty ||
        (renewalId != null && status.renewalId != renewalId)) {
      throw const OwnerRepositoryException(
        'paymentUnverified',
        apiCode: 'RENEWAL_MISMATCH',
      );
    }
  }

  Future<void> _submit() async {
    if (_isSubmitting ||
        _isCheckingStatus ||
        _blockedByExistingAttempt ||
        (_renewal != null && _renewal!.paymentStatus != 'FAILED')) {
      return;
    }
    final preview = _preview;
    final phone = _phoneController.text.trim();
    if (preview == null || phone.isEmpty) {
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
      _renewal = null;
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
        phone: phone,
        idempotencyKey: _idempotencyKey,
      );
      _validate(renewal, preview.invoiceId);
      if (ownerKey != null) {
        if (renewal.resolved) {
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
        _applyStatus(renewal);
      }
    } on OwnerRepositoryException catch (error) {
      if (error.apiCode == 'RENEWAL_ALREADY_PENDING' ||
          error.apiCode == 'RENEWAL_MISMATCH') {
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
    if (_isCheckingStatus || _isSubmitting) return;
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
      _validate(renewal, _renewal!.invoiceId, renewalId);
      if (ownerKey != null && renewal.resolved) {
        await _attemptStore.clear(ownerKey, renewal.invoiceId);
      }
      if (mounted) {
        _applyStatus(renewal);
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
    return FutureBuilder<RenewalPreview>(
      future: _previewFuture,
      builder: (context, snapshot) {
        final ui = _PaymentLayout(context, this);
        return ui.sheet(snapshot);
      },
    );
  }
}

class _PaymentLayout extends BillingLayout {
  _PaymentLayout(super.context, this.state);
  final _RenewalPaymentSheetState state;
  bool get busy => state._isSubmitting || state._isCheckingStatus;

  void close() => Navigator.of(context).pop(state._renewal?.activated == true);
  void reload() => state._reloadPreview();
  Widget closeButton() => IconButton(
    onPressed: close,
    tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
    icon: ico(Icons.close_rounded, 23, muted),
    visualDensity: VisualDensity.compact,
    padding: EdgeInsets.zero,
  );
  Widget sheet(AsyncSnapshot<RenewalPreview> snapshot) {
    final error = snapshot.error;
    final key = error is OwnerRepositoryException
        ? error.messageKey
        : 'apiRequestFailed';
    final message = error is OwnerRepositoryException
        ? switch (error.apiCode) {
            'INVOICE_CHANGED' => l(
              'The renewal invoice has changed. Review the latest invoice.',
              'Ankara imebadilika. Kagua ankara ya sasa.',
            ),
            'RENEWAL_NOT_AVAILABLE' => l(
              'Renewal is available when your subscription expires.',
              'Unaweza kulipia usajili muda wake ukiisha.',
            ),
            'RENEWAL_INVOICE_NOT_FOUND' => l(
              'No open renewal invoice.',
              'Hakuna ankara ya kulipia usajili.',
            ),
            _ => strings.text(key),
          }
        : strings.text(key);
    return AnimatedPadding(
      duration: const Duration(milliseconds: 150),
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Material(
        color: surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 22),
            child: snapshot.connectionState != ConnectionState.done
                ? const Padding(
                    padding: EdgeInsets.all(48),
                    child: Center(child: CircularProgressIndicator()),
                  )
                : error != null
                ? col([
                    Align(alignment: Alignment.topRight, child: closeButton()),
                    txt(message, 16, ink, reg, TextAlign.center),
                    gap(22),
                    primary(strings.text('retry'), onPressed: reload),
                  ])
                : renewal(snapshot.requireData),
          ),
        ),
      ),
    );
  }

  Widget phone() => col([
    txt(l('Mobile money number', 'Namba ya malipo'), 14, ink, bold),
    gap(9),
    TextField(
      controller: state._phoneController,
      enabled: !busy,
      keyboardType: TextInputType.phone,
      onChanged: (_) => state._editPhone(),
      decoration: InputDecoration(
        hintText: '07XX XXX XXX',
        prefixIcon: ico(Icons.phone_android_rounded, 20, muted),
        filled: true,
        fillColor: dark ? const Color(0xff171b25) : const Color(0xfff9fbff),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: border),
        ),
      ),
    ),
  ]);
  Widget errorNotice() => pad(
    txt(
      strings.text(state._errorMessageKey!),
      14,
      v.danger,
      reg,
      TextAlign.center,
    ),
    0,
    10,
  );
  Widget renewal(RenewalPreview preview) {
    final status = state._renewal;
    final start = status == null && !state._blockedByExistingAttempt;
    final ok = status?.activated == true;
    final failed = status?.paymentStatus == 'FAILED';
    final waiting = const {
      'PENDING',
      'INITIATING',
    }.contains(status?.paymentStatus);
    final amount = money(preview.currency, preview.amount);

    final title = start
        ? l('Renew subscription', 'Lipia usajili')
        : ok
        ? l('Subscription renewed', 'Usajili umelipiwa')
        : failed
        ? l('Payment failed', 'Malipo yameshindikana')
        : waiting
        ? l('Payment pending', 'Inasubiri malipo')
        : l('Payment unverified', 'Malipo hayajathibitishwa');
    final hint = ok
        ? l(
            'You can manage your sites again.',
            'Unaweza kusimamia maeneo yako tena.',
          )
        : failed
        ? l(
            'Check your number and try again.',
            'Kagua namba yako, kisha ujaribu tena.',
          )
        : waiting
        ? l(
            'Approve the request on your phone, then check the payment status.',
            'Thibitisha ombi kwenye simu yako, kisha angalia hali ya malipo.',
          )
        : l(
            'Check the current payment before trying again.',
            'Angalia hali ya malipo kabla ya kujaribu tena.',
          );
    final label = ok
        ? l('Done', 'Imekamilika')
        : failed
        ? l('Try again', 'Jaribu tena')
        : l('Check payment status', 'Angalia hali ya malipo');
    return col([
      Center(
        child: Container(
          height: 4,
          width: 44,
          decoration: BoxDecoration(
            color: border,
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
      gap(17),
      if (start) ...[
        lane([
          Expanded(child: fit(txt(title, 24, ink, heavy))),
          sp(10),
          closeButton(),
        ]),
        gap(21),
        box(
          lane([
            disc(Icons.receipt_long_outlined, d: 43, fill: surface),
            sp(14),
            Expanded(
              child: col([
                txt(
                  preview.billingInterval == 'MONTHLY'
                      ? l('Monthly fee', 'Ada ya mwezi')
                      : l('Subscription fee', 'Ada ya usajili'),
                  14,
                  muted,
                ),
                gap(2),
                txt(amount, 24, ink, heavy),
              ]),
            ),
          ]),
          fill: mint,
          x: 15,
          y: 15,
          shadow: false,
          r: 16,
        ),
        gap(23),
        phone(),
        gap(14),
        lane([
          ico(Icons.lock_outline_rounded, 18, muted),
          sp(8),
          Expanded(
            child: txt(
              l(
                'Approve the request on your phone. Keep your PIN private.',
                'Thibitisha ombi kwenye simu yako. Usitoe PIN yako.',
              ),
              14,
              muted,
              reg,
            ),
          ),
        ], align: CrossAxisAlignment.start),
        if (state._errorMessageKey != null) errorNotice(),
        gap(22),
        primary(
          l('Request payment · $amount', 'Omba malipo · $amount'),
          arrow: true,
          onPressed: busy ? null : state._submit,
          loading: state._isSubmitting,
        ),
      ] else ...[
        Stack(
          children: [
            Center(
              child: disc(
                ok
                    ? Icons.check_rounded
                    : failed
                    ? Icons.close_rounded
                    : waiting
                    ? Icons.schedule_rounded
                    : Icons.receipt_long_outlined,
                d: 68,
                r: 34,
                tint: ok
                    ? accent
                    : failed
                    ? v.danger
                    : v.warning,
                fill: ok
                    ? mint
                    : failed
                    ? v.dangerSurface
                    : v.warningSurface,
              ),
            ),
            Align(alignment: Alignment.topRight, child: closeButton()),
          ],
        ),
        gap(17),
        txt(title, 24, ink, heavy, TextAlign.center),
        gap(9),
        pad(txt(hint, 15, muted, reg, TextAlign.center), 10),
        gap(22),
        if (failed)
          phone()
        else
          box(
            col([
              detail(l('Amount', 'Kiasi'), amount, strong: true),
              line(),
              detail(
                ok
                    ? l('Next renewal', 'Malipo yajayo')
                    : l('Management', 'Usimamizi'),
                ok ? nextDate(status?.validUntil) : l('Locked', 'Umefungwa'),
              ),
            ]),
            y: 0,
            x: 15,
            r: 16,
            shadow: false,
          ),
        if (state._errorMessageKey != null) errorNotice(),
        gap(24),
        primary(
          label,
          onPressed: ok
              ? close
              : failed
              ? (busy ? null : state._submit)
              : state._blockedByExistingAttempt
              ? reload
              : state._checkStatus,
          loading: busy,
          ic: ok ? Icons.check_rounded : Icons.refresh_rounded,
        ),
      ],
      gap(4),
      secondary(
        state.widget.invoice != null && !ok
            ? l('Back to invoice', 'Rudi kwenye ankara')
            : l('Back to dashboard', 'Rudi kwenye muhtasari'),
        onPressed: close,
      ),
    ]);
  }
}
