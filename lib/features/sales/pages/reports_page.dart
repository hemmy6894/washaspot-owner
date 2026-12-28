import 'dart:math';

import 'package:file_saver/file_saver.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../app/washaspot_theme.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/primary_button.dart';

enum _ReportState { form, processing, ready, failed, expired }

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  _ReportState _state = _ReportState.form;
  String _format = 'CSV';
  String? _exportId;
  OwnerReportExport? _export;
  String? _error;
  bool _busy = false;

  String get _idempotencyKey =>
      'report-${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 32)}';

  Future<void> _create() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final now = DateTime.now().toUtc();
    final from = DateTime.utc(now.year, now.month, 1).toIso8601String();
    final to = DateTime.utc(
      now.year,
      now.month + 1,
      1,
    ).subtract(const Duration(microseconds: 1)).toIso8601String();
    try {
      final result = await context
          .read<ReportRepository>()
          .createGuestSalesExport(
            from: from,
            to: to,
            format: _format,
            idempotencyKey: _idempotencyKey,
          );
      if (!mounted) return;
      setState(() {
        _exportId = result.exportId;
        _export = result;
        _state = _stateFor(result.status);
      });
    } on OwnerRepositoryException catch (error) {
      if (mounted) {
        setState(() {
          _state = _ReportState.failed;
          _error = AppStrings.of(context).text(error.messageKey);
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _state = _ReportState.failed;
          _error = AppStrings.of(context).text('reportRequestFailed');
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _checkStatus() async {
    final id = _exportId;
    if (id == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await context.read<ReportRepository>().fetchReportExport(
        id,
      );
      if (!mounted) return;
      setState(() {
        _state = _stateFor(result.status);
        _export = result;
      });
    } on OwnerRepositoryException catch (error) {
      if (mounted) {
        setState(() {
          _state = error.apiCode == 'EXPORT_EXPIRED'
              ? _ReportState.expired
              : _ReportState.failed;
          _error = AppStrings.of(context).text(error.messageKey);
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _state = _ReportState.failed;
          _error = AppStrings.of(context).text('reportRequestFailed');
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _download(OwnerReportExport export) async {
    try {
      final bytes = await context.read<ReportRepository>().downloadReportExport(
        export,
      );
      await FileSaver.instance.saveFile(
        name: 'WashaSpot-guest-sales-${export.exportId}',
        bytes: bytes,
        fileExtension: export.format.toLowerCase(),
        mimeType: export.format == 'CSV' ? MimeType.csv : MimeType.pdf,
      );
    } on OwnerRepositoryException catch (error) {
      if (mounted) {
        setState(() {
          _state = error.apiCode == 'EXPORT_EXPIRED'
              ? _ReportState.expired
              : _ReportState.failed;
          _error = AppStrings.of(context).text(error.messageKey);
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = AppStrings.of(context).text('reportDownloadFailed'),
        );
      }
    }
  }

  _ReportState _stateFor(String status) => switch (status) {
    'READY' => _ReportState.ready,
    'FAILED' => _ReportState.failed,
    'EXPIRED' => _ReportState.expired,
    _ => _ReportState.processing,
  };

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final label = switch (_state) {
      _ReportState.form => strings.text('reportsAndExports'),
      _ReportState.processing => strings.text('preparingReport'),
      _ReportState.ready => strings.text('reportReady'),
      _ReportState.failed => strings.text('reportFailed'),
      _ReportState.expired => strings.text('reportExpired'),
    };
    return Scaffold(
      appBar: OwnerAppBar(title: label),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ListView(
                  children: [
                    Text(
                      strings.text('reportFiltersDescription'),
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 18),
                    if (_state == _ReportState.form ||
                        _state == _ReportState.failed ||
                        _state == _ReportState.expired) ...[
                      Text(
                        strings.text('reportType'),
                        style: theme.textTheme.labelLarge,
                      ),
                      const SizedBox(height: 7),
                      Card(
                        child: ListTile(
                          title: Text(strings.text('guestSalesFeesRefunds')),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        strings.text('periodAndScope'),
                        style: theme.textTheme.labelLarge,
                      ),
                      const SizedBox(height: 7),
                      Card(
                        child: ListTile(
                          title: Text(strings.text('thisMonth')),
                          subtitle: Text(strings.text('allLocations')),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(value: 'CSV', label: Text('CSV')),
                          ButtonSegment(value: 'PDF', label: Text('PDF')),
                        ],
                        selected: {_format},
                        onSelectionChanged: (value) =>
                            setState(() => _format = value.first),
                      ),
                    ] else ...[
                      NoticeCard(
                        title: label,
                        message:
                            _error ??
                            switch (_state) {
                              _ReportState.processing => strings.text(
                                'exportProcessingHint',
                              ),
                              _ReportState.ready => strings.text(
                                'reportAccessHint',
                              ),
                              _ReportState.failed => strings.text(
                                'reportFailureHint',
                              ),
                              _ReportState.expired => strings.text(
                                'reportExpiredHint',
                              ),
                              _ReportState.form => '',
                            },
                        color:
                            _state == _ReportState.failed ||
                                _state == _ReportState.expired
                            ? context.ownerColors.danger
                            : _state == _ReportState.ready
                            ? context.ownerColors.success
                            : context.ownerColors.warning,
                        surface:
                            _state == _ReportState.failed ||
                                _state == _ReportState.expired
                            ? context.ownerColors.dangerSurface
                            : _state == _ReportState.ready
                            ? context.ownerColors.successSurface
                            : context.ownerColors.warningSurface,
                      ),
                    ],
                  ],
                ),
              ),
              PrimaryButton(
                label: _busy
                    ? strings.text('loading')
                    : switch (_state) {
                        _ReportState.form => strings.text('generateReport'),
                        _ReportState.processing => strings.text(
                          'checkExportStatus',
                        ),
                        _ReportState.ready => strings.text('downloadReport'),
                        _ReportState.failed || _ReportState.expired =>
                          strings.text('reviewReportFilters'),
                      },
                onPressed: _busy
                    ? null
                    : switch (_state) {
                        _ReportState.form => _create,
                        _ReportState.processing => _checkStatus,
                        _ReportState.ready => () {
                          final export = _export;
                          if (export != null) _download(export);
                        },
                        _ReportState.failed ||
                        _ReportState.expired => () => setState(() {
                          _state = _ReportState.form;
                          _exportId = null;
                          _export = null;
                          _error = null;
                        }),
                      },
              ),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(strings.text('backToReports')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
