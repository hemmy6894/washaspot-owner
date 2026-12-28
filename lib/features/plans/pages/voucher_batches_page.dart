import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_controller.dart';
import '../../../app/app_strings.dart';
import '../../../app/washaspot_theme.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/owner_bottom_navigation.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/secondary_text_button.dart';
import 'voucher_batch_detail_page.dart';

enum _Screen { batches, preview, pending, failed, ready }

class _VoucherData {
  const _VoucherData(this.batches, this.sites, this.plans);
  final List<OwnerVoucherBatch> batches;
  final List<OwnerSite> sites;
  final List<OwnerWifiPlan> plans;
}

/// PAGE 22. All four status/preview states remain inside this page.
class VoucherBatchesPage extends StatefulWidget {
  const VoucherBatchesPage({super.key});

  @override
  State<VoucherBatchesPage> createState() => _VoucherBatchesPageState();
}

class _VoucherBatchesPageState extends State<VoucherBatchesPage> {
  late Future<_VoucherData> _data;
  _VoucherData? _loaded;
  _Screen _screen = _Screen.batches;
  OwnerSite? _site;
  OwnerWifiPlan? _plan;
  OwnerVoucherBatch? _batch;
  int _quantity = 20;
  bool _busy = false;
  String? _errorKey;

  bool get _fixture =>
      context.read<VoucherRepository>() is FixtureOwnerRepository;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    final voucherRepo = context.read<VoucherRepository>();
    final siteRepo = context.read<SiteRepository>();
    final planRepo = context.read<WifiPlanRepository>();
    _data = _fetch(voucherRepo, siteRepo, planRepo);
  }

  Future<_VoucherData> _fetch(
    VoucherRepository voucherRepo,
    SiteRepository siteRepo,
    WifiPlanRepository planRepo,
  ) async {
    final batches = await voucherRepo.fetchVoucherBatches();
    final sites = await siteRepo.fetchSites();
    final plans = await planRepo.fetchPlans();
    return _VoucherData(batches, sites, plans);
  }

  void _initialize(_VoucherData data) {
    if (identical(_loaded, data)) return;
    _loaded = data;
    if (_fixture && _site == null && _plan == null) _quantity = 100;
    _site =
        data.sites.where((item) => item.siteId == _site?.siteId).firstOrNull ??
        data.sites.firstOrNull;
    final choices = _plansAtSite(data, _site?.siteId);
    _plan =
        choices.where((item) => item.planId == _plan?.planId).firstOrNull ??
        choices.firstOrNull;
  }

  List<OwnerWifiPlan> _plansAtSite(_VoucherData data, String? siteId) => data
      .plans
      .where(
        (item) =>
            item.enabled &&
            item.siteId == siteId &&
            (item.accessChannel == 'BOTH' ||
                item.accessChannel == 'VOUCHER_ONLY'),
      )
      .toList();

  void _back() {
    if (_busy) return;
    if (_screen == _Screen.batches) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _screen = _Screen.batches;
        _batch = null;
        _errorKey = null;
        _reload();
      });
    }
  }

  void _selectTab(int index) {
    final app = context.read<AppController>();
    Navigator.of(context).pop();
    app.requestTab(index);
  }

  void _chooseQuantity() {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final quantity in [20, 30, if (_fixture) 100])
              ListTile(
                title: Text(
                  '$quantity ${AppStrings.of(sheet).text('vouchers')}',
                ),
                onTap: () {
                  Navigator.of(sheet).pop();
                  setState(() => _quantity = quantity);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _choosePlan(_VoucherData data) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheet) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final site in data.sites)
              for (final plan in _plansAtSite(data, site.siteId))
                ListTile(
                  title: Text(plan.name),
                  subtitle: Text(site.name),
                  onTap: () {
                    Navigator.of(sheet).pop();
                    setState(() {
                      _site = site;
                      _plan = plan;
                    });
                  },
                ),
          ],
        ),
      ),
    );
  }

  Future<void> _openBatch(OwnerVoucherBatch candidate) async {
    setState(() {
      _busy = true;
      _errorKey = null;
    });
    try {
      // Re-read the persisted request. A list item alone is never proof of issue.
      final batch = await context.read<VoucherRepository>().fetchVoucherBatch(
        candidate.batchId,
      );
      if (!mounted) return;
      if (batch.batchId != candidate.batchId) {
        setState(() => _errorKey = 'apiRequestFailed');
        return;
      }
      setState(() {
        _batch = batch;
        final data = _loaded;
        if (data != null) {
          _site = data.sites
              .where((site) => site.siteId == batch.siteId)
              .firstOrNull;
          _plan = data.plans
              .where(
                (plan) =>
                    plan.planId == batch.planId && plan.siteId == batch.siteId,
              )
              .firstOrNull;
        }
        _quantity = batch.requestedQuantity;
        _screen = batch.isReady
            ? _Screen.ready
            : batch.status == 'FAILED'
            ? _Screen.failed
            : _Screen.pending;
        if (batch.status != 'GENERATING' &&
            batch.status != 'FAILED' &&
            !batch.isReady) {
          _errorKey = 'invalidApiResponse';
        }
      });
    } on OwnerRepositoryException catch (error) {
      if (mounted) setState(() => _errorKey = error.messageKey);
    } catch (_) {
      if (mounted) setState(() => _errorKey = 'apiRequestFailed');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _openDetail() {
    final batch = _batch;
    if (batch == null || !batch.isReady) return;
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => VoucherBatchDetailPage(batchId: batch.batchId),
      ),
    );
  }

  String _siteName(_VoucherData data) =>
      data.sites
          .where((site) => site.siteId == _batch?.siteId)
          .firstOrNull
          ?.name ??
      _site?.name ??
      '';

  String _duration(AppStrings strings) {
    final hours = (_plan?.durationSeconds ?? 0) ~/ 3600;
    return hours == 0 ? '—' : '$hours-${strings.text('hour')}';
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final title = switch (_screen) {
      _Screen.batches => 'voucherBatches',
      _Screen.preview => 'previewVoucher',
      _Screen.pending => 'generatingVouchers',
      _Screen.failed => 'batchNotCreated',
      _Screen.ready => 'voucherGeneration',
    };
    return PopScope(
      canPop: _screen == _Screen.batches && !_busy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _screen != _Screen.batches) _back();
      },
      child: Scaffold(
        appBar: OwnerAppBar(
          title: strings.text(title),
          leading: BackButton(onPressed: _back),
          showDivider: true,
        ),
        bottomNavigationBar: OwnerBottomNavigation(
          selectedIndex: 2,
          hasAccess: context.watch<AppController>().hasSubscriptionAccess,
          onDestinationSelected: _selectTab,
        ),
        body: SafeArea(
          child: FutureBuilder<_VoucherData>(
            future: _data,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                final error = snapshot.error;
                return _PageState(
                  message: strings.text(
                    error is OwnerRepositoryException
                        ? error.messageKey
                        : 'apiRequestFailed',
                  ),
                  action: TextButton(
                    onPressed: () => setState(_reload),
                    child: Text(strings.text('retry')),
                  ),
                );
              }
              final data = snapshot.data!;
              _initialize(data);
              return Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(18, 10, 18, 20),
                      children: [
                        Text(
                          _subtitle(data, strings),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 22),
                        if (_errorKey != null) ...[
                          NoticeCard(
                            title: strings.text(
                              _errorKey == 'voucherGenerationUnavailableMessage'
                                  ? 'voucherGenerationUnavailable'
                                  : 'apiRequestFailed',
                            ),
                            message: strings.text(_errorKey!),
                            color: context.ownerColors.danger,
                            surface: context.ownerColors.dangerSurface,
                            showAccentBar: true,
                          ),
                          const SizedBox(height: 14),
                        ],
                        if (_screen == _Screen.batches) _form(data, strings),
                        if (_screen == _Screen.preview) _preview(strings),
                        if (_screen == _Screen.pending)
                          NoticeCard(
                            title: strings.text('waitingConfirmation'),
                            message: strings.text('batchMayStillProcess'),
                            color: context.ownerColors.warning,
                            surface: context.ownerColors.warningSurface,
                            showAccentBar: true,
                          ),
                        if (_screen == _Screen.failed)
                          NoticeCard(
                            title: strings.text('generationFailed'),
                            message: strings.text('safeRetryDraftHint'),
                            color: context.ownerColors.danger,
                            surface: context.ownerColors.dangerSurface,
                            showAccentBar: true,
                          ),
                        if (_screen == _Screen.ready)
                          NoticeCard(
                            title: strings.text('voucherReadyDynamic', {
                              'id': _batch!.batchId,
                            }),
                            message: strings.text('vouchersCreatedOnce', {
                              'count': _batch!.voucherCount,
                            }),
                            color: context.ownerColors.success,
                            surface: context.ownerColors.successSurface,
                            showAccentBar: true,
                          ),
                      ],
                    ),
                  ),
                  _footer(data, strings),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  String _subtitle(_VoucherData data, AppStrings strings) => switch (_screen) {
    _Screen.batches => strings.text('issueAndTrackCodes'),
    _Screen.preview =>
      '${strings.text('weekdayBatch')} · ${_siteName(data)} · '
          '$_quantity ${strings.text('vouchers')}',
    _Screen.pending =>
      '${_siteName(data)} · ${strings.text('batchRequestPending')}',
    _Screen.failed =>
      '${_siteName(data)} · ${strings.text('existingRequestChecked')}',
    _Screen.ready =>
      '${_siteName(data)} · ${_duration(strings)} ${strings.text('pass')}',
  };

  Widget _form(_VoucherData data, AppStrings strings) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (data.batches.isEmpty)
          Card(child: ListTile(title: Text(strings.text('noVoucherBatches'))))
        else
          for (final batch in data.batches)
            Card(
              child: ListTile(
                title: Text(
                  _fixture
                      ? strings.text('weekdayBatch')
                      : '${strings.text('voucherBatch')} ${batch.batchId}',
                ),
                subtitle: Text(
                  batch.isReady
                      ? '${batch.voucherCount} ${strings.text('issuedCount').toLowerCase()} '
                            '· ${batch.redeemedCount ?? 0} ${strings.text('redeemed').toLowerCase()}'
                      : '${strings.text(batch.status == 'FAILED' ? 'batchNotCreated' : 'generatingVouchers')} · '
                            '${batch.requestedQuantity} ${strings.text('vouchers')}',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: _busy ? null : () => _openBatch(batch),
              ),
            ),
        const SizedBox(height: 14),
        Text(
          strings.text('newBatchQuantity'),
          style: theme.textTheme.labelLarge,
        ),
        const SizedBox(height: 5),
        _Field(
          value: '$_quantity ${strings.text('vouchers')}',
          onTap: _chooseQuantity,
        ),
        const SizedBox(height: 14),
        Text(strings.text('sitePlanLayout'), style: theme.textTheme.labelLarge),
        const SizedBox(height: 5),
        _Field(
          value: _site != null && _plan != null
              ? '${_site!.name} · ${_duration(strings)} · ${strings.text('printable')}'
              : strings.text('noPlansYet'),
          onTap: () => _choosePlan(data),
        ),
      ],
    );
  }

  Widget _preview(AppStrings strings) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Text(
                    '${_duration(strings)} Wi-Fi ${strings.text('pass')}',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.onPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            strings.text('demoOnly'),
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: context.ownerColors.accent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            strings.text('sampleLayoutOnly'),
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 5),
                          Text(
                            strings.text('notRedeemable'),
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 69,
                      height: 69,
                      decoration: BoxDecoration(
                        color: theme.scaffoldBackgroundColor,
                        border: Border.all(color: theme.colorScheme.outline),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: Text(
                          strings.text('qrPreview'),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: context.ownerColors.accent,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            title: Text(strings.text('printLayout')),
            subtitle: Text(strings.text('a4SixCards')),
          ),
        ),
      ],
    );
  }

  Widget _footer(_VoucherData data, AppStrings strings) {
    final primary = switch (_screen) {
      _Screen.batches => strings.text('reviewAndGenerate'),
      _Screen.preview =>
        '${strings.text('generate')} $_quantity ${strings.text('vouchers')}',
      _Screen.pending => strings.text('checkBatchStatus'),
      _Screen.failed => strings.text('reviewVoucherDraft'),
      _Screen.ready => strings.text('printOrExportBatch'),
    };
    final secondary = _screen == _Screen.batches
        ? strings.text('openExistingBatch')
        : _screen == _Screen.preview
        ? strings.text('backToBatchDetails')
        : strings.text('backToVoucherBatches');
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: Theme.of(context).colorScheme.outline),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PrimaryButton(
            label: primary,
            isLoading: _busy,
            enabled:
                !_busy &&
                (_screen != _Screen.batches ||
                    (_site != null && _plan != null)),
            onPressed: () {
              if (_screen == _Screen.batches) {
                setState(() {
                  _screen = _Screen.preview;
                  _errorKey = null;
                });
              } else if (_screen == _Screen.preview) {
                // The deployed API only persists a FAILED attempt until the
                // private voucher provisioner exists. Do not issue a live batch.
                setState(
                  () => _errorKey = 'voucherGenerationUnavailableMessage',
                );
              } else if (_screen == _Screen.pending && _batch != null) {
                _openBatch(_batch!);
              } else if (_screen == _Screen.failed) {
                setState(() {
                  _screen = _Screen.batches;
                  _errorKey = null;
                });
              } else if (_screen == _Screen.ready) {
                _openDetail();
              }
            },
          ),
          const SizedBox(height: 2),
          SecondaryTextButton(
            label: secondary,
            foregroundColor: context.ownerColors.accent,
            onPressed:
                _busy || (_screen == _Screen.batches && data.batches.isEmpty)
                ? null
                : () {
                    if (_screen == _Screen.batches && data.batches.isNotEmpty) {
                      _openBatch(
                        data.batches
                                .where((batch) => batch.isReady)
                                .firstOrNull ??
                            data.batches.first,
                      );
                    } else if (_screen != _Screen.batches) {
                      _back();
                    }
                  },
          ),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.value, required this.onTap});
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surface,
    borderRadius: BorderRadius.circular(12),
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Theme.of(context).colorScheme.outline),
        ),
        child: Text(value, style: Theme.of(context).textTheme.bodyMedium),
      ),
    ),
  );
}

class _PageState extends StatelessWidget {
  const _PageState({required this.message, required this.action});
  final String message;
  final Widget action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [Text(message), const SizedBox(height: 12), action],
      ),
    ),
  );
}
