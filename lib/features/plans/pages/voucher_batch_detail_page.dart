import 'dart:math';
import 'dart:typed_data';

import 'package:file_saver/file_saver.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:printing/printing.dart';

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

enum _BatchView { detail, export, revoke }

class _BatchDetail {
  const _BatchDetail(this.batch, this.siteName, this.planName);

  final OwnerVoucherBatch batch;
  final String? siteName;
  final String? planName;
}

/// PAGE 22C. Print/export (22B) and revocation review (22D) are local states.
class VoucherBatchDetailPage extends StatefulWidget {
  const VoucherBatchDetailPage({super.key, required this.batchId});

  final String batchId;

  @override
  State<VoucherBatchDetailPage> createState() => _VoucherBatchDetailPageState();
}

class _VoucherBatchDetailPageState extends State<VoucherBatchDetailPage> {
  late Future<_BatchDetail> _detail;
  _BatchView _view = _BatchView.detail;
  OwnerVoucherExport? _export;
  OwnerVoucherRevocation? _revocation;
  String _exportKey = _newKey('export');
  final String _revocationKey = _newKey('revoke');
  String? _errorKey;
  bool _busy = false;

  static String _newKey(String kind) =>
      'voucher-$kind-${DateTime.now().microsecondsSinceEpoch}-'
      '${Random.secure().nextInt(0x7fffffff)}';

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    final vouchers = context.read<VoucherRepository>();
    final sites = context.read<SiteRepository>();
    final plans = context.read<WifiPlanRepository>();
    _detail = _fetchDetail(vouchers, sites, plans);
  }

  Future<_BatchDetail> _fetchDetail(
    VoucherRepository vouchers,
    SiteRepository sites,
    WifiPlanRepository plans,
  ) async {
    final batch = await vouchers.fetchVoucherBatch(widget.batchId);
    if (batch.batchId != widget.batchId) {
      throw const OwnerRepositoryException('invalidApiResponse');
    }
    String? siteName;
    String? planName;
    try {
      final site = await sites.fetchSite(batch.siteId);
      if (site.siteId == batch.siteId) siteName = site.name;
    } catch (_) {
      // The batch itself remains readable if site-details permission differs.
    }
    try {
      final plan = await plans.fetchPlan(batch.planId);
      if (plan.planId == batch.planId && plan.siteId == batch.siteId) {
        planName = plan.name;
      }
    } catch (_) {
      // The batch itself remains readable if plan-details permission differs.
    }
    return _BatchDetail(batch, siteName, planName);
  }

  void _back() {
    if (_busy) return;
    if (_view == _BatchView.detail) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _view = _BatchView.detail;
        _errorKey = null;
        _reload();
      });
    }
  }

  void _selectTab(int index) {
    if (_busy) return;
    final app = context.read<AppController>();
    Navigator.of(context).pop();
    app.requestTab(index);
  }

  void _showCodes(OwnerVoucherBatch batch) async {
    if (!batch.isReady || _busy) return;
    setState(() {
      _busy = true;
      _errorKey = null;
    });
    try {
      final codes = await context
          .read<VoucherRepository>()
          .fetchIssuedVoucherCodes(batch.batchId);
      if (!mounted) return;
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (sheet) => SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(sheet).height * .7,
            child: Column(
              children: [
                Text(
                  AppStrings.of(sheet).text('viewIssuedCodes'),
                  style: Theme.of(sheet).textTheme.titleLarge,
                ),
                Expanded(
                  child: codes.isEmpty
                      ? Center(
                          child: Text(
                            AppStrings.of(sheet).text('noVoucherCodes'),
                          ),
                        )
                      : ListView.builder(
                          itemCount: codes.length,
                          itemBuilder: (context, index) => ListTile(
                            leading: const Icon(Icons.qr_code_2_rounded),
                            title: Text(codes[index]['code'] ?? ''),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      );
    } on OwnerRepositoryException catch (error) {
      if (mounted) setState(() => _errorKey = error.messageKey);
    } catch (_) {
      if (mounted) setState(() => _errorKey = 'apiRequestFailed');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _createExport() async {
    setState(() {
      _busy = true;
      _errorKey = null;
    });
    try {
      final result = await context.read<VoucherRepository>().createPdfExport(
        batchId: widget.batchId,
        idempotencyKey: _exportKey,
      );
      if (!mounted) return;
      if (result.batchId != widget.batchId || result.exportId.isEmpty) {
        setState(() => _errorKey = 'invalidApiResponse');
        return;
      }
      setState(() => _export = result);
    } on OwnerRepositoryException catch (error) {
      if (mounted) setState(() => _errorKey = error.messageKey);
    } catch (_) {
      if (mounted) setState(() => _errorKey = 'apiRequestFailed');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _checkExport() async {
    final current = _export;
    if (current == null) return;
    setState(() {
      _busy = true;
      _errorKey = null;
    });
    try {
      final result = await context
          .read<VoucherRepository>()
          .fetchPdfExportStatus(
            batchId: widget.batchId,
            exportId: current.exportId,
          );
      if (!mounted) return;
      if (result.batchId != widget.batchId ||
          result.exportId != current.exportId) {
        setState(() => _errorKey = 'invalidApiResponse');
        return;
      }
      setState(() => _export = result);
    } on OwnerRepositoryException catch (error) {
      if (mounted) setState(() => _errorKey = error.messageKey);
    } catch (_) {
      if (mounted) setState(() => _errorKey = 'apiRequestFailed');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _downloadExport() async {
    final current = _export;
    if (current == null || current.status != 'READY') return;
    setState(() {
      _busy = true;
      _errorKey = null;
    });
    try {
      final bytes = await _pdfBytes(current);
      await FileSaver.instance.saveFile(
        name: 'WashaSpot-vouchers-${widget.batchId}',
        bytes: bytes,
        fileExtension: 'pdf',
        mimeType: MimeType.pdf,
      );
    } on OwnerRepositoryException catch (error) {
      if (mounted) setState(() => _errorKey = error.messageKey);
    } catch (_) {
      if (mounted) setState(() => _errorKey = 'voucherExportSaveFailed');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<Uint8List> _pdfBytes(OwnerVoucherExport export) async {
    // Repository rechecks READY and the exact download path before bytes load.
    final bytes = await context.read<VoucherRepository>().downloadPdfExport(
      batchId: widget.batchId,
      exportId: export.exportId,
    );
    if (bytes.length < 4 ||
        bytes[0] != 0x25 ||
        bytes[1] != 0x50 ||
        bytes[2] != 0x44 ||
        bytes[3] != 0x46) {
      throw StateError('Invalid PDF');
    }
    return bytes;
  }

  Future<void> _printExport() async {
    final current = _export;
    if (current == null || current.status != 'READY') return;
    setState(() {
      _busy = true;
      _errorKey = null;
    });
    try {
      final bytes = await _pdfBytes(current);
      await Printing.layoutPdf(
        name: 'WashaSpot-vouchers-${widget.batchId}',
        onLayout: (_) async => bytes,
      );
    } on OwnerRepositoryException catch (error) {
      if (mounted) setState(() => _errorKey = error.messageKey);
    } catch (_) {
      if (mounted) setState(() => _errorKey = 'voucherPrintFailed');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _exportAction({bool print = false}) {
    final export = _export;
    if (export == null) {
      _createExport();
    } else if (export.status == 'PENDING') {
      _checkExport();
    } else if (export.status == 'READY') {
      if (print) {
        _printExport();
      } else {
        _downloadExport();
      }
    } else {
      // A new key is used only after the previous export has a terminal status.
      setState(() {
        _export = null;
        _exportKey = _newKey('export');
        _errorKey = null;
      });
    }
  }

  Future<void> _requestRevocation(OwnerVoucherBatch batch) async {
    if (!batch.isReady || (batch.unusedCount ?? 0) <= 0) return;
    setState(() {
      _busy = true;
      _errorKey = null;
    });
    try {
      final result = await context
          .read<VoucherRepository>()
          .requestUnusedRevocation(
            batchId: widget.batchId,
            idempotencyKey: _revocationKey,
          );
      if (!mounted) return;
      if (result.batchId != widget.batchId || result.revocationId.isEmpty) {
        setState(() => _errorKey = 'invalidApiResponse');
        return;
      }
      setState(() {
        _revocation = result;
        if (result.status == 'CONFIRMED' && result.revokedCount > 0) _reload();
      });
    } on OwnerRepositoryException catch (error) {
      if (mounted) setState(() => _errorKey = error.messageKey);
    } catch (_) {
      if (mounted) setState(() => _errorKey = 'apiRequestFailed');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _checkRevocation() async {
    final current = _revocation;
    if (current == null) return;
    setState(() {
      _busy = true;
      _errorKey = null;
    });
    try {
      final result = await context
          .read<VoucherRepository>()
          .fetchRevocationStatus(
            batchId: widget.batchId,
            revocationId: current.revocationId,
          );
      if (!mounted) return;
      if (result.batchId != widget.batchId ||
          result.revocationId != current.revocationId) {
        setState(() => _errorKey = 'invalidApiResponse');
        return;
      }
      setState(() {
        _revocation = result;
        if (result.status == 'CONFIRMED' && result.revokedCount > 0) _reload();
      });
    } on OwnerRepositoryException catch (error) {
      if (mounted) setState(() => _errorKey = error.messageKey);
    } catch (_) {
      if (mounted) setState(() => _errorKey = 'apiRequestFailed');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final title = switch (_view) {
      _BatchView.detail =>
        context.read<VoucherRepository>() is FixtureOwnerRepository
            ? strings.text('weekdayBatch')
            : strings.text('voucherBatch'),
      _BatchView.export => strings.text('printOrExport'),
      _BatchView.revoke => strings.text('revokeUnusedCodesQuestion'),
    };
    return PopScope(
      canPop: _view == _BatchView.detail && !_busy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _view != _BatchView.detail) _back();
      },
      child: Scaffold(
        appBar: OwnerAppBar(
          title: title,
          leading: BackButton(onPressed: _back),
          showDivider: true,
        ),
        bottomNavigationBar: OwnerBottomNavigation(
          selectedIndex: 2,
          hasAccess: context.watch<AppController>().hasSubscriptionAccess,
          onDestinationSelected: _selectTab,
        ),
        body: SafeArea(
          child: FutureBuilder<_BatchDetail>(
            future: _detail,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                final error = snapshot.error;
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        strings.text(
                          error is OwnerRepositoryException
                              ? error.messageKey
                              : 'apiRequestFailed',
                        ),
                      ),
                      TextButton(
                        onPressed: () => setState(_reload),
                        child: Text(strings.text('retry')),
                      ),
                    ],
                  ),
                );
              }
              final detail = snapshot.data!;
              return Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(18, 10, 18, 20),
                      children: [
                        Text(
                          _subtitle(detail, strings),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 22),
                        if (_errorKey != null) ...[
                          NoticeCard(
                            title: strings.text('apiRequestFailed'),
                            message: strings.text(_errorKey!),
                            color: context.ownerColors.danger,
                            surface: context.ownerColors.dangerSurface,
                            showAccentBar: true,
                          ),
                          const SizedBox(height: 14),
                        ],
                        if (_view == _BatchView.detail)
                          _detailBody(detail, strings),
                        if (_view == _BatchView.export)
                          _exportBody(detail, strings),
                        if (_view == _BatchView.revoke)
                          _revokeBody(detail, strings),
                      ],
                    ),
                  ),
                  _footer(detail, strings),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  String _subtitle(_BatchDetail detail, AppStrings strings) {
    final batch = detail.batch;
    final displayId =
        context.read<VoucherRepository>() is FixtureOwnerRepository
        ? 'VB-001'
        : voucherBatchReference(batch.batchId);
    final site = detail.siteName ?? strings.text('locationNotReported');
    final plan = detail.planName;
    return _view == _BatchView.revoke
        ? '$displayId · $site'
        : '$displayId · $site${plan == null ? '' : ' · $plan'}';
  }

  Widget _detailBody(_BatchDetail detail, AppStrings strings) {
    final batch = detail.batch;
    final theme = Theme.of(context);
    if (!batch.isReady) {
      return NoticeCard(
        title: strings.text(
          batch.status == 'FAILED' ? 'batchNotCreated' : 'generatingVouchers',
        ),
        message: strings.text(
          batch.status == 'FAILED'
              ? 'voucherBatchFailed'
              : 'voucherBatchPending',
        ),
        color: batch.status == 'FAILED'
            ? context.ownerColors.danger
            : context.ownerColors.warning,
        surface: batch.status == 'FAILED'
            ? context.ownerColors.dangerSurface
            : context.ownerColors.warningSurface,
        showAccentBar: true,
      );
    }
    return Card(
      child: InkWell(
        onTap: _busy ? null : () => _showCodes(batch),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                strings.text('vouchersIssuedDynamic', {
                  'count': batch.voucherCount,
                }),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                strings.text('redeemedUnusedDynamic', {
                  'redeemed': batch.redeemedCount ?? '—',
                  'unused': batch.unusedCount ?? '—',
                }),
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.qr_code_2_rounded,
                    size: 19,
                    color: context.ownerColors.accent,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      strings.text('viewUnusedCodes'),
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: context.ownerColors.accent,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: context.ownerColors.accent,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _exportBody(_BatchDetail detail, AppStrings strings) {
    if (!detail.batch.isReady) return _detailBody(detail, strings);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NoticeCard(
          title: strings.text('vouchersReadyDynamic', {
            'count': detail.batch.voucherCount,
          }),
          message: strings.text('printWillNotGenerateAgain'),
          color: context.ownerColors.success,
          surface: context.ownerColors.successSurface,
          showAccentBar: true,
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    strings.text('printPreview'),
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.onPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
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
        if (_export != null) ...[
          const SizedBox(height: 12),
          Text(strings.text('exportStatus', {'status': _export!.status})),
          if (_export!.status == 'PENDING')
            Text(
              strings.text('voucherExportNotReady'),
              style: theme.textTheme.bodySmall,
            ),
        ],
      ],
    );
  }

  Widget _revokeBody(_BatchDetail detail, AppStrings strings) {
    final batch = detail.batch;
    final result = _revocation;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NoticeCard(
          title: strings.text('unusedVouchersDynamic', {
            'count': batch.unusedCount ?? 0,
          }),
          message: strings.text('redeemedNotIncluded'),
          color: context.ownerColors.warning,
          surface: context.ownerColors.warningSurface,
          showAccentBar: true,
        ),
        if (result != null) ...[
          const SizedBox(height: 12),
          NoticeCard(
            title: result.status == 'CONFIRMED' && result.revokedCount > 0
                ? strings.text('revocationConfirmed', {
                    'count': result.revokedCount,
                  })
                : strings.text('revocationStatus', {'status': result.status}),
            message: result.status == 'PENDING'
                ? strings.text('revocationPending')
                : result.status == 'CONFIRMED' && result.revokedCount > 0
                ? strings.text('revocationConfirmedDetail')
                : strings.text('noAppliedStatusYet'),
            color: result.status == 'CONFIRMED' && result.revokedCount > 0
                ? context.ownerColors.success
                : context.ownerColors.warning,
            surface: result.status == 'CONFIRMED' && result.revokedCount > 0
                ? context.ownerColors.successSurface
                : context.ownerColors.warningSurface,
            showAccentBar: true,
          ),
        ],
      ],
    );
  }

  Widget _footer(_BatchDetail detail, AppStrings strings) {
    final batch = detail.batch;
    final ready = batch.isReady;
    final firstLabel = switch (_view) {
      _BatchView.detail => strings.text('printOrExportExistingBatch'),
      _BatchView.export =>
        _export == null
            ? strings.text('downloadPrintablePdf')
            : switch (_export!.status) {
                'PENDING' => strings.text('checkExportStatus'),
                'READY' => strings.text('downloadPrintablePdf'),
                _ => strings.text('retryExport'),
              },
      _BatchView.revoke =>
        _revocation == null
            ? strings.text('confirmRevocation')
            : _revocation!.status == 'PENDING'
            ? strings.text('checkRevocationStatus')
            : strings.text('done'),
    };
    final secondLabel = switch (_view) {
      _BatchView.detail => strings.text('reviewRevokeUnused'),
      _BatchView.export => strings.text('printThisBatch'),
      _BatchView.revoke => strings.text('keepVoucherCodes'),
    };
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
            label: firstLabel,
            cornerRadius: 12,
            backgroundColor: _view == _BatchView.revoke
                ? context.ownerColors.danger
                : null,
            foregroundColor: _view == _BatchView.revoke
                ? Theme.of(context).colorScheme.onError
                : null,
            isLoading: _busy,
            enabled:
                !_busy &&
                ready &&
                (_view != _BatchView.revoke || (batch.unusedCount ?? 0) > 0),
            onPressed: () {
              if (_view == _BatchView.detail) {
                setState(() {
                  _view = _BatchView.export;
                  _errorKey = null;
                });
              } else if (_view == _BatchView.export) {
                _exportAction();
              } else if (_revocation == null) {
                _requestRevocation(batch);
              } else if (_revocation!.status == 'PENDING') {
                _checkRevocation();
              } else {
                _back();
              }
            },
          ),
          const SizedBox(height: 2),
          SecondaryTextButton(
            label: secondLabel,
            foregroundColor: context.ownerColors.accent,
            onPressed:
                _busy ||
                    (_view == _BatchView.detail &&
                        (!ready || (batch.unusedCount ?? 0) <= 0))
                ? null
                : () {
                    if (_view == _BatchView.detail) {
                      setState(() {
                        _view = _BatchView.revoke;
                        _errorKey = null;
                      });
                    } else if (_view == _BatchView.export) {
                      _exportAction(print: true);
                    } else {
                      _back();
                    }
                  },
          ),
        ],
      ),
    );
  }
}
