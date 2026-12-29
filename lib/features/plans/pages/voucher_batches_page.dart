import '../voucher_batch_cards.dart';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/data/owner_repositories.dart';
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
  const VoucherBatchesPage({super.key, this.siteId, this.initialSiteId});
  final String? initialSiteId;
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
    final selected = _site?.siteId ?? widget.initialSiteId;
    _site = selected == null
        ? data.sites.firstOrNull
        : data.sites.where((item) => item.siteId == selected).firstOrNull;
    if (selected == null && _plansAtSite(data, _site?.siteId).isEmpty) {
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

  Future<void> _generate() async {
    if (_busy || _screen != _Screen.preview) return;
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
      if (batch.batchId != candidate.batchId ||
          batch.siteId != candidate.siteId ||
          batch.planId != candidate.planId ||
          batch.requestedQuantity != candidate.requestedQuantity) {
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

  Future<void> _openDetail(
    OwnerVoucherBatch batch, {
    bool export = false,
  }) async {
    if (!batch.isReady || _busy) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            VoucherBatchDetailPage(batchId: batch.batchId, openExport: export),
      ),
    );
    if (mounted) {
      setState(() {
        _screen = _Screen.batches;
        _batch = null;
        _reload();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = VoucherLayout(context);
    return FutureBuilder<_VoucherData>(
      future: _data,
      builder: (context, snap) {
        if (snap.hasError) {
          return u.page(u.vouchers, [
            u.error(snap.error, retryAction: () => setState(_reload)),
          ]);
        }
        if (snap.connectionState != ConnectionState.done) {
          return u.page(u.vouchers, [u.waiting()]);
        }
        final data = snap.requireData;
        _initialize(data);
        return PopScope(
          canPop: !_busy && _screen == _Screen.batches,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _back();
          },
          child: switch (_screen) {
            _Screen.batches => _batches(u, data),
            _Screen.preview => _preview(u),
            _ => _result(u),
          },
        );
      },
    );
  }

  Widget _batches(VoucherLayout u, _VoucherData data) {
    if (_site == null &&
        (widget.initialSiteId != null || data.sites.isNotEmpty)) {
      return u.page(u.vouchers, [
        u.note(
          Icons.place_outlined,
          u.l(
            'Location unavailable. Go back and select a location.',
            'Eneo halipatikani. Rudi uchague eneo.',
          ),
        ),
      ], onBack: _back);
    }
    final options = _plansAtSite(data, _site?.siteId);
    final recent = data.batches
        .where((b) => _site == null || b.siteId == _site!.siteId)
        .toList();
    final names = {for (final p in data.plans) (p.siteId, p.planId): p.name};
    return u.page(
      u.vouchers,
      [
        u.h(u.l('New batch', 'Kundi jipya')),
        u.gap(13),
        if (_site != null)
          u.dropdown(
            u.loc,
            _site!.siteId,
            {for (final s in data.sites) s.siteId: s.name},
            _busy
                ? null
                : (id) {
                    if (id != null) {
                      setState(() {
                        _site = data.sites.firstWhere((s) => s.siteId == id);
                        _plan = _plansAtSite(data, id).firstOrNull;
                        _errorKey = null;
                      });
                    }
                  },
            icon: Icons.place_outlined,
          ),
        if (_plan == null)
          u.note(
            Icons.info_outline,
            _site == null
                ? u.l('Add a location first.', 'Ongeza eneo kwanza.')
                : u.l(
                    'Create an active plan first.',
                    'Unda kifurushi kinachopatikana kwanza.',
                  ),
          )
        else ...[
          u.dropdown(
            u.plan,
            _plan!.planId,
            {for (final p in options) p.planId: '${p.name}  ·  ${u.price(p)}'},
            _busy
                ? null
                : (id) {
                    if (id != null) {
                      setState(
                        () => _plan = options.firstWhere((p) => p.planId == id),
                      );
                    }
                  },
            icon: Icons.wifi,
          ),
          u.txt(u.l('How many vouchers?', 'Vocha ngapi?'), 14, u.ink, bold),
          u.gap(9),
          u.quantities(
            _quantity,
            _busy ? null : (n) => setState(() => _quantity = n),
          ),
          u.gap(18),
          u.primary(
            u.l('Review $_quantity vouchers', 'Kagua vocha $_quantity'),
            arrow: true,
            onPressed: _busy
                ? null
                : () => setState(() {
                    _errorKey = null;
                    _screen = _Screen.preview;
                  }),
          ),
        ],
        if (_errorKey != null) u.issue(_errorKey!),
        if (_busy) u.waiting(),
        u.gap(28),
        u.h(u.l('Recent batches', 'Makundi ya karibuni'), '${recent.length}'),
        u.gap(12),
        if (recent.isEmpty)
          u.txt(u.l('No batches yet', 'Bado hakuna makundi'), 15, u.muted),
        for (final b in recent) ...[
          u.recent(
            b,
            _site?.name ?? '—',
            b.planName ??
                names[(b.siteId, b.planId)] ??
                u.strings.text('voucherBatch'),
            _busy ? null : () => b.isReady ? _openDetail(b) : _openBatch(b),
          ),
          u.gap(13),
        ],
      ],
      onBack: _back,
      trailing: IconButton(
        tooltip: u.l('Refresh voucher batches', 'Pakia makundi upya'),
        onPressed: _busy ? null : () => setState(_reload),
        icon: u.ico(Icons.refresh_rounded),
      ),
    );
  }

  Widget _preview(VoucherLayout u) {
    final plan = _plan!;
    final off =
        !plan.voucherIssuanceEnabled ||
        context.read<VoucherRepository>() is! VoucherIssuer ||
        _errorKey == 'voucherGenerationUnavailableMessage';
    return u.page(
      u.l('Voucher preview', 'Mfano wa vocha'),
      [
        u.marker(
          u.label(plan.name, _quantity),
          Icons.confirmation_number_outlined,
        ),
        u.gap(20),
        if (off) ...[
          u.banner(
            Icons.info_outline_rounded,
            u.l('Issuing unavailable', 'Utoaji haupatikani'),
            u.l('No vouchers were created.', 'Hakuna vocha zilizotolewa.'),
            warn: true,
          ),
          u.gap(17),
        ],
        u.ticket(
          _site?.guestWifiName ?? plan.guestWifiName ?? _site?.name ?? 'Wi-Fi',
          _site?.name ?? '—',
          plan.name,
          u.price(plan),
          u.period(plan.durationSeconds, plan.name),
        ),
        u.gap(13),
        u.note(
          Icons.info_outline_rounded,
          u.l(
            'Sample only. This code cannot be used.',
            'Huu ni mfano. Msimbo huu hautumiki.',
          ),
        ),
        u.gap(21),
        u.rows([
          (
            u.l('Layout', 'Mpangilio'),
            u.l('6 per A4 page', '6 kwa ukurasa wa A4'),
          ),
          (u.l('Pages', 'Kurasa'), '${(_quantity / 6).ceil()}'),
        ]),
        if (!off && _errorKey != null) u.issue(_errorKey!),
      ],
      onBack: _back,
      actions: [
        if (!off)
          u.primary(
            u.l('Create $_quantity vouchers', 'Unda vocha $_quantity'),
            ic: Icons.confirmation_number_outlined,
            loading: _busy,
            onPressed: _generate,
          ),
        u.secondary(
          u.l('Edit batch', 'Hariri kundi'),
          onPressed: _busy ? null : _back,
        ),
      ],
    );
  }

  Widget _result(VoucherLayout u) {
    final b = _batch!,
        pending = _screen == _Screen.pending,
        failed = _screen == _Screen.failed,
        good = _screen == _Screen.ready;
    final name = b.planName ?? _plan?.name ?? u.strings.text('voucherBatch');
    final done = b.unusedCount != 0;
    return u.page(
      pending
          ? u.l('Creating vouchers', 'Vocha zinaandaliwa')
          : failed
          ? u.l('Batch failed', 'Kundi limeshindikana')
          : u.l('Vouchers ready', 'Vocha ziko tayari'),
      [
        u.marker('${_site?.name ?? '—'}  ·  $name', Icons.place_outlined),
        u.gap(26),
        u.box(
          u.col([
            u.gap(8),
            Center(
              child: u.disc(
                pending
                    ? Icons.schedule
                    : failed
                    ? Icons.error_outline_rounded
                    : Icons.check_rounded,
                d: 68,
                r: 34,
                fill: good
                    ? u.mint
                    : failed
                    ? u.v.dangerSurface
                    : u.v.warningSurface,
                tint: good
                    ? u.accent
                    : failed
                    ? u.v.danger
                    : u.v.warning,
              ),
            ),
            u.gap(18),
            u.txt(
              pending
                  ? u.l(
                      '$_quantity vouchers requested',
                      'Vocha $_quantity zimeombwa',
                    )
                  : failed
                  ? u.l('Could not finish', 'Imeshindikana kukamilisha')
                  : u.l(
                      '${b.voucherCount} vouchers issued',
                      'Vocha ${b.voucherCount} zimetolewa',
                    ),
              21,
              u.ink,
              heavy,
              TextAlign.center,
            ),
            u.gap(10),
            u.txt(
              pending
                  ? u.l(
                      'Check this batch again shortly.',
                      'Kagua kundi hili tena hivi punde.',
                    )
                  : failed
                  ? u.l(
                      'Check this batch before trying again.',
                      'Kagua kundi hili kabla ya kujaribu tena.',
                    )
                  : done
                  ? u.l(
                      'Your vouchers are ready to print.',
                      'Vocha ziko tayari kuchapishwa.',
                    )
                  : u.l('No unused vouchers.', 'Hakuna vocha zilizobaki.'),
              15,
              u.muted,
              reg,
              TextAlign.center,
            ),
            u.gap(18),
            u.line(),
            u.detail(
              u.priceLabel,
              b.priceAmount == null
                  ? u.price(_plan)
                  : u.money(b.priceAmount, b.currency),
            ),
            u.line(),
            u.detail(
              u.duration,
              u.period(b.durationSeconds ?? _plan?.durationSeconds ?? 0, name),
            ),
          ]),
          y: 17,
        ),
        if (!good) ...[
          u.gap(20),
          u.note(
            Icons.info_outline_rounded,
            u.l(
              'Keep this batch to avoid duplicates.',
              'Tumia kundi hili ili usirudie ombi.',
            ),
          ),
        ],
        if (_errorKey != null) u.issue(_errorKey!),
      ],
      onBack: _back,
      actions: [
        u.primary(
          good
              ? (done ? u.printLabel : u.batch)
              : failed
              ? u.l('Review draft', 'Kagua rasimu')
              : u.check,
          ic: good
              ? Icons.print_outlined
              : failed
              ? Icons.edit_outlined
              : Icons.refresh,
          loading: _busy,
          onPressed: good
              ? () => _openDetail(b, export: done)
              : failed
              ? _back
              : () => _openBatch(b),
        ),
        u.secondary(u.vouchers, onPressed: _busy ? null : _back),
      ],
    );
  }
}
