import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../app/washaspot_theme.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/primary_button.dart';

enum _ReportState { form, processing, ready, failed }

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  _ReportState _state = _ReportState.form;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final label = switch (_state) {
      _ReportState.form => strings.text('reportsAndExports'),
      _ReportState.processing => strings.text('preparingReport'),
      _ReportState.ready => strings.text('reportReady'),
      _ReportState.failed => strings.text('reportFailed'),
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
                    if (_state == _ReportState.form) ...[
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
                    ] else ...[
                      NoticeCard(
                        title: label,
                        message: switch (_state) {
                          _ReportState.processing => strings.text(
                            'exportProcessingHint',
                          ),
                          _ReportState.ready => strings.text(
                            'reportAccessHint',
                          ),
                          _ReportState.failed => strings.text(
                            'reportFailureHint',
                          ),
                          _ReportState.form => '',
                        },
                        color: _state == _ReportState.failed
                            ? context.ownerColors.danger
                            : _state == _ReportState.ready
                            ? context.ownerColors.success
                            : context.ownerColors.warning,
                        surface: _state == _ReportState.failed
                            ? context.ownerColors.dangerSurface
                            : _state == _ReportState.ready
                            ? context.ownerColors.successSurface
                            : context.ownerColors.warningSurface,
                      ),
                      if (_state == _ReportState.processing) ...[
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: () =>
                              setState(() => _state = _ReportState.ready),
                          child: Text(strings.text('showReadyResult')),
                        ),
                        OutlinedButton(
                          onPressed: () =>
                              setState(() => _state = _ReportState.failed),
                          child: Text(strings.text('showFailedResult')),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
              PrimaryButton(
                label: switch (_state) {
                  _ReportState.form => strings.text('generateReport'),
                  _ReportState.processing => strings.text('checkExportStatus'),
                  _ReportState.ready => strings.text('downloadReport'),
                  _ReportState.failed => strings.text('reviewReportFilters'),
                },
                onPressed: () => setState(() {
                  if (_state == _ReportState.form ||
                      _state == _ReportState.failed) {
                    _state = _ReportState.processing;
                  } else if (_state == _ReportState.processing) {
                    _state = _ReportState.ready;
                  } else {
                    _state = _ReportState.form;
                  }
                }),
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
