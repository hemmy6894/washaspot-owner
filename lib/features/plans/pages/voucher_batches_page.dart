import 'package:intl/intl.dart';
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
import '../plan_display.dart';
import '../voucher_batch_cards.dart';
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
  const VoucherBatchesPage({super.key, this.siteId});
  final String? siteId;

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
    return _VoucherData(
      batches
          .where((b) => widget.siteId == null || b.siteId == widget.siteId)
          .toList(),
      sites
          .where((s) => widget.siteId == null || s.siteId == widget.siteId)
          .toList(),
      plans,
    );
  }

  void _initialize(_VoucherData data) {
    if (identical(_loaded, data)) return;
    _loaded = data;
    if (_fixture && _site == null && _plan == null) _quantity = 100;
    _site =
        data.sites.where((item) => item.siteId == _site?.siteId).firstOrNull ??
        data.sites.firstOrNull;
    if (_plansAtSite(data, _site?.siteId).isEmpty) {
      _site =
          data.sites
              .where((site) => _plansAtSite(data, site.siteId).isNotEmpty)
              .firstOrNull ??
          _site;
    }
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

  String _price(OwnerWifiPlan plan, AppStrings strings) {
    final amount = NumberFormat.decimalPattern('en').format(plan.priceAmount);
    final price = strings.text('batchPrice', {
      'price': '${plan.currency} $amount',
    });
    return withPlanDuration(strings, plan, price);
  }

  void _choosePlan(_VoucherData data, AppStrings strings) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.only(bottom: 16),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Text(
                strings.text('batchPlan'),
                style: Theme.of(sheet).textTheme.titleMedium,
              ),
            ),
            for (final site in data.sites)
              for (final plan in _plansAtSite(data, site.siteId))
                ListTile(
                  title: Text(plan.name),
                  subtitle: Text('${site.name} · ${_price(plan, strings)}'),
                  trailing:
                      plan.planId == _plan?.planId &&
                          site.siteId == _site?.siteId
                      ? Icon(
                          Icons.check_circle_rounded,
                          color: context.ownerColors.accent,
                        )
                      : null,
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

  Future<void> _generate() async {
    if (_busy) return;
    final repository = context.read<VoucherRepository>();
    final plan = _plan;
    if (repository is! VoucherIssuer ||
        plan == null ||
        !plan.voucherIssuanceEnabled) {
      setState(() => _errorKey = 'voucherGenerationUnavailableMessage');
      return;
    }
    setState(() {
      _busy = true;
      _errorKey = null;
    });
    try {
      final receipt = await (repository as VoucherIssuer).issueBatch(
        plan,
        _quantity,
      );
      if (!mounted) return;
      setState(() {
        _batch = receipt;
        _screen = _Screen.pending;
      });
      await _openBatch(receipt);
    } on OwnerRepositoryException catch (e) {
      if (mounted) setState(() => _errorKey = e.messageKey);
    } catch (_) {
      if (mounted) setState(() => _errorKey = 'apiRequestFailed');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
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

  Future<void> _openDetail(OwnerVoucherBatch batch) async {
    if (!batch.isReady || _busy) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => VoucherBatchDetailPage(batchId: batch.batchId),
      ),
    );
    if (mounted && _screen == _Screen.batches) setState(_reload);
  }

  String _siteName(_VoucherData data) =>
      data.sites
          .where((site) => site.siteId == _batch?.siteId)
          .firstOrNull
          ?.name ??
      _site?.name ??
      '';

  String _planTitle(AppStrings strings) =>
      _plan?.name ?? strings.text('voucherBatch');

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
    final nav = NavigationBarTheme.of(context);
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
          actions: [
            if (_screen == _Screen.batches)
              IconButton(
                icon: const Icon(Icons.refresh_rounded),
                tooltip: strings.text('batchRefresh'),
                onPressed: _busy ? null : () => setState(_reload),
              ),
          ],
        ),
        bottomNavigationBar: NavigationBarTheme(
          data: nav.copyWith(
            iconTheme: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.selected)
                  ? IconThemeData(color: context.ownerColors.accent)
                  : nav.iconTheme?.resolve(states),
            ),
          ),
          child: OwnerBottomNavigation(
            selectedIndex: 2,
            hasAccess: context.watch<AppController>().hasSubscriptionAccess,
            onDestinationSelected: _selectTab,
          ),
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
              if (_screen == _Screen.batches) return _batches(data, strings);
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
                              'id': voucherBatchReference(_batch!.batchId),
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
                  _footer(strings),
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
      '${_planTitle(strings)} · ${_siteName(data)} · '
          '$_quantity ${strings.text('vouchers')}',
    _Screen.pending =>
      '${_siteName(data)} · ${strings.text('batchRequestPending')}',
    _Screen.failed =>
      '${_siteName(data)} · ${strings.text('existingRequestChecked')}',
    _Screen.ready => '${_siteName(data)} · ${_planTitle(strings)}',
  };

  Widget _batches(_VoucherData data, AppStrings strings) {
    final theme = Theme.of(context);
    final accent = context.ownerColors.accent;
    final site = _site;
    final plan = _plan;
    final sites = {for (final item in data.sites) item.siteId: item.name};
    final plans = {
      for (final item in data.plans) (item.siteId, item.planId): item.name,
    };
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
          itemCount: data.batches.length + 1,
          itemBuilder: (context, index) {
            if (index > 0) {
              final batch = data.batches[index - 1];
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: VoucherBatchCard(
                  batch: batch,
                  site:
                      sites[batch.siteId] ??
                      strings.text('locationNotReported'),
                  plan: _fixture
                      ? strings.text('weekdayBatch')
                      : plans[(batch.siteId, batch.planId)] ??
                            strings.text('voucherBatch'),
                  onTap: _busy
                      ? null
                      : () {
                          if (batch.isReady) {
                            _openDetail(batch);
                          } else {
                            _openBatch(batch);
                          }
                        },
                ),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_errorKey != null) ...[
                  Text(
                    strings.text(_errorKey!),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: context.ownerColors.danger,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  children: [
                    Text(
                      strings.text('newBatch'),
                      style: theme.textTheme.titleMedium,
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.print_outlined,
                          size: 16,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            strings.text('batchPaper'),
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (site == null || plan == null)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Text(strings.text('batchNoPlans')),
                    ),
                  )
                else
                  NewVoucherBatchCard(
                    plan: plan.name,
                    site: site.name,
                    price: _price(plan, strings),
                    quantity: _quantity,
                    onPlan: _busy ? null : () => _choosePlan(data, strings),
                    onQuantity: _busy
                        ? null
                        : (count) => setState(() => _quantity = count),
                    onReview: _busy
                        ? null
                        : () => setState(() {
                            _screen = _Screen.preview;
                            _errorKey = null;
                          }),
                  ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        strings.text('batchHistory'),
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    const SizedBox(width: 8),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: context.ownerColors.successSurface,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 2,
                        ),
                        child: Text(
                          '${data.batches.length}',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: accent,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (data.batches.isEmpty)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.confirmation_number_outlined),
                      title: Text(strings.text('noVoucherBatches')),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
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
                    _planTitle(strings),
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

  Widget _footer(AppStrings strings) {
    final primary = switch (_screen) {
      _Screen.batches => null,
      _Screen.preview =>
        '${strings.text('generate')} $_quantity ${strings.text('vouchers')}',
      _Screen.pending => strings.text('checkBatchStatus'),
      _Screen.failed => strings.text('reviewVoucherDraft'),
      _Screen.ready => strings.text('printOrExportBatch'),
    };
    if (primary == null) return const SizedBox.shrink();
    final secondary = _screen == _Screen.preview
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
            enabled: !_busy,
            onPressed: () {
              if (_screen == _Screen.preview) {
                _generate();
              } else if (_screen == _Screen.pending && _batch != null) {
                _openBatch(_batch!);
              } else if (_screen == _Screen.failed) {
                _back();
              } else if (_screen == _Screen.ready) {
                _openDetail(_batch!);
              }
            },
          ),
          const SizedBox(height: 2),
          SecondaryTextButton(
            label: secondary,
            foregroundColor: context.ownerColors.accent,
            onPressed: _busy ? null : _back,
          ),
        ],
      ),
    );
  }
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
