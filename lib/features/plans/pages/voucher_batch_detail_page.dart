import '../voucher_batch_cards.dart';
import '../plan_display.dart';

import 'dart:math';
import 'dart:typed_data';

import 'package:file_saver/file_saver.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:printing/printing.dart';

import '../../../app/app_strings.dart';
import '../../../core/data/owner_repositories.dart';

enum _BatchView { detail, export, revoke }

class _BatchDetail {
  const _BatchDetail(this.batch, this.siteName, this.planName);

  final OwnerVoucherBatch batch;
  final String? siteName;
  final String? planName;
}

/// PAGE 22C. Print/export (22B) and revocation review (22D) are local states.
class VoucherBatchDetailPage extends StatefulWidget {
  const VoucherBatchDetailPage({
    super.key,
    required this.batchId,
    this.openExport = false,
  });
  final bool openExport;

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
    if (widget.openExport) _view = _BatchView.export;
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
    String? planName = batch.planName;
    try {
      final site = await sites.fetchSite(batch.siteId);
      if (site.siteId == batch.siteId) siteName = site.name;
    } catch (_) {
      // The batch itself remains readable if site-details permission differs.
    }
    try {
      final plan = await plans.fetchPlan(batch.planId);
      if (plan.planId == batch.planId && plan.siteId == batch.siteId) {
        planName ??= plan.name;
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
    if (_busy) return;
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
    if (_busy || !batch.isReady || (batch.unusedCount ?? 0) <= 0) return;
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
    final u = VoucherLayout(context);
    return FutureBuilder<_BatchDetail>(
      future: _detail,
      builder: (context, snap) {
        if (snap.hasError) {
          return u.page(u.batch, [
            u.error(snap.error, retryAction: () => setState(_reload)),
          ]);
        }
        if (snap.connectionState != ConnectionState.done) {
          return u.page(u.batch, [u.waiting()]);
        }
        final d = snap.requireData, b = d.batch;
        if (!b.isReady) {
          return u.page(u.batch, [
            u.txt(
              u.strings.text(
                b.status == 'FAILED' ? 'batchNotCreated' : 'generatingVouchers',
              ),
            ),
            u.secondary(u.check, onPressed: () => setState(_reload)),
          ]);
        }
        return PopScope(
          canPop: !_busy && _view == _BatchView.detail,
          onPopInvokedWithResult: (popped, _) {
            if (!popped) _back();
          },
          child: switch (_view) {
            _BatchView.detail => _details(u, d),
            _BatchView.export => _pdf(u, d),
            _BatchView.revoke => _cancel(u, d),
          },
        );
      },
    );
  }

  void _open(_BatchView next) {
    if (!_busy) {
      setState(() {
        _view = next;
        _errorKey = null;
      });
    }
  }

  Widget _details(VoucherLayout u, _BatchDetail d) {
    final b = d.batch, unused = d.batch.unusedCount;
    final left = unused != null && unused > 0;
    return u.page(
      u.batch,
      [
        u.marker(
          '${d.siteName ?? '—'}  ·  ${b.createdAt == null ? voucherBatchReference(b.batchId) : u.when(b.createdAt, time: true)}',
          Icons.place_outlined,
        ),
        u.gap(19),
        u.box(
          u.col([
            u.lane([
              Expanded(
                child: u.txt(
                  d.planName ?? u.strings.text('voucherBatch'),
                  20,
                  u.ink,
                  heavy,
                ),
              ),
              u.badge(u.l('Ready', 'Tayari')),
            ]),
            u.gap(5),
            u.txt(u.money(b.priceAmount, b.currency), 15, u.muted),
            u.gap(23),
            u.lane([
              u.score(
                Icons.confirmation_number_outlined,
                '${b.voucherCount}',
                u.l('Issued', 'Jumla'),
              ),
              u.score(
                Icons.check_circle_outline,
                '${b.redeemedCount ?? '—'}',
                u.l('Used', 'Zimetumika'),
              ),
              u.score(
                Icons.sell_outlined,
                '${unused ?? '—'}',
                u.l('Unused', 'Zimebaki'),
              ),
            ]),
            if (b.redeemedCount != null) ...[u.gap(19), u.usage(b, height: 8)],
            if ((b.revokedCount ?? 0) > 0)
              u.detail(u.l('Cancelled', 'Zilizofutwa'), '${b.revokedCount}'),
          ]),
        ),
        u.gap(24),
        u.h(u.l('Manage batch', 'Simamia kundi')),
        u.gap(12),
        u.group([
          u.item(
            Icons.visibility_outlined,
            u.l('View codes', 'Angalia misimbo'),
            u.l('Keep them private.', 'Weka misimbo kwa siri.'),
            onTap: _busy ? null : () => _showCodes(b),
          ),
          if (left)
            u.item(
              Icons.block,
              u.l('Cancel unused vouchers', 'Futa vocha zilizobaki'),
              u.l('$unused eligible', 'Vocha $unused'),
              red: true,
              onTap: () => _open(_BatchView.revoke),
            ),
        ]),
        if (_busy) u.waiting(),
        if (_errorKey != null) u.issue(_errorKey!),
      ],
      onBack: _back,
      actions: [
        if (unused != 0)
          u.primary(
            u.printLabel,
            ic: Icons.print_outlined,
            onPressed: _busy ? null : () => _open(_BatchView.export),
          ),
        u.secondary(u.vouchers, onPressed: _busy ? null : _back),
      ],
    );
  }

  Widget _pdf(VoucherLayout u, _BatchDetail d) {
    final b = d.batch, n = b.unusedCount, status = _export?.status;
    final ready = status == 'READY',
        pending = status == 'PENDING',
        failed = status == 'FAILED' || status == 'EXPIRED';
    final action = ready
        ? u.l('Download PDF', 'Pakua PDF')
        : pending
        ? u.check
        : failed
        ? u.retry
        : u.l('Prepare PDF', 'Andaa PDF');
    return u.page(
      u.printLabel,
      [
        u.marker(
          u.label(d.planName ?? u.batch, b.voucherCount),
          Icons.confirmation_number_outlined,
        ),
        u.gap(21),
        if (ready) ...[
          u.banner(
            Icons.done,
            u.l('PDF ready', 'PDF iko tayari'),
            u.l('Keep this file private.', 'Weka faili hili kwa siri.'),
          ),
          u.gap(15),
        ] else if (status != null) ...[
          u.banner(
            Icons.info_outline,
            pending
                ? u.l('Preparing PDF', 'PDF inaandaliwa')
                : status == 'EXPIRED'
                ? u.l('PDF expired', 'Muda wa PDF umeisha')
                : u.l('PDF unavailable', 'PDF haipatikani'),
            u.strings.text('voucherExportNotReady'),
            warn: true,
          ),
          u.gap(15),
        ],
        if (n != null)
          u.pdf((n / 6).ceil())
        else
          u.txt('PDF  ·  A4', 20, u.ink, heavy),
        u.gap(19),
        u.rows([
          (u.loc, d.siteName ?? '—'),
          (u.l('Vouchers', 'Vocha'), '${n ?? '—'}'),
          (u.priceLabel, u.money(b.priceAmount, b.currency)),
        ]),
        u.gap(19),
        u.note(
          Icons.lock_outline_rounded,
          u.l(
            'The PDF contains working voucher codes.',
            'PDF ina misimbo ya vocha halisi.',
          ),
        ),
        if (_errorKey != null) u.issue(_errorKey!),
      ],
      onBack: _back,
      actions: [
        u.primary(
          action,
          ic: ready
              ? Icons.download_rounded
              : pending
              ? Icons.refresh
              : Icons.picture_as_pdf_outlined,
          loading: _busy,
          onPressed: n == 0 ? null : () => _exportAction(),
        ),
        if (ready)
          u.secondary(
            u.strings.text('printThisBatch'),
            onPressed: _busy ? null : () => _exportAction(print: true),
          ),
        u.secondary(
          u.l('Back to batch', 'Rudi kwenye kundi'),
          onPressed: _busy ? null : _back,
        ),
      ],
    );
  }

  Widget _cancel(VoucherLayout u, _BatchDetail d) {
    final b = d.batch, n = b.unusedCount ?? 0, r = _revocation;
    final pending = r?.status == 'PENDING';
    final confirmed =
        r != null &&
        r.status == 'CONFIRMED' &&
        r.revokedCount > 0 &&
        r.revokedCount == r.requestedCount;
    return u.page(
      u.l('Cancel vouchers', 'Futa vocha'),
      [
        u.marker(
          '${d.siteName ?? '—'}  ·  ${d.planName ?? u.batch}',
          Icons.place_outlined,
        ),
        u.gap(21),
        if (r == null) ...[
          u.box(
            u.col([
              u.gap(12),
              Center(
                child: u.disc(
                  Icons.block,
                  d: 62,
                  r: 32,
                  fill: u.v.dangerSurface,
                  tint: u.v.danger,
                ),
              ),
              u.gap(20),
              u.txt(
                u.l('Cancel $n unused vouchers?', 'Futa vocha $n zilizobaki?'),
                21,
                u.ink,
                heavy,
                TextAlign.center,
              ),
              u.gap(11),
              u.txt(
                u.l(
                  'Guests will no longer be able to use these codes.',
                  'Wageni hawataweza kutumia misimbo hii tena.',
                ),
                15,
                u.muted,
                reg,
                TextAlign.center,
              ),
              u.gap(17),
              u.line(),
              u.detail(
                u.l('Already used', 'Zilizotumika'),
                '${b.redeemedCount ?? '—'}',
              ),
              u.line(),
              u.detail(u.l('To cancel', 'Zitakazofutwa'), '$n'),
            ]),
            y: 19,
          ),
          u.gap(19),
          u.note(
            Icons.info_outline,
            u.l(
              'Active passes keep their expiry time.',
              'Muda wa vifurushi vinavyotumika hautabadilika.',
            ),
          ),
        ] else
          u.banner(
            confirmed ? Icons.done : Icons.info_outline,
            confirmed
                ? u.strings.text('revocationConfirmed', {
                    'count': r.revokedCount,
                  })
                : pending
                ? u.l('Pending', 'Inasubiri')
                : u.l('Not confirmed', 'Haijathibitishwa'),
            u.strings.text(
              pending
                  ? 'revocationPending'
                  : confirmed
                  ? 'revocationConfirmedDetail'
                  : 'noAppliedStatusYet',
            ),
            warn: !confirmed,
          ),
        if (_errorKey != null) u.issue(_errorKey!),
      ],
      onBack: _back,
      actions: [
        if (r == null)
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xffa32c24),
              minimumSize: const Size(0, 53),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
            onPressed: _busy || n <= 0 ? null : () => _requestRevocation(b),
            child: u.txt(
              u.l('Cancel $n vouchers', 'Futa vocha $n'),
              16,
              white,
              bold,
            ),
          )
        else if (pending)
          u.primary(u.check, onPressed: _checkRevocation, loading: _busy),
        u.secondary(
          r == null
              ? u.l('Keep vouchers', 'Usifute vocha')
              : u.l('Back to batch', 'Rudi kwenye kundi'),
          onPressed: _busy ? null : _back,
        ),
      ],
    );
  }
}
