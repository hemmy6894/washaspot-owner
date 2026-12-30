import 'dart:math';

import 'package:file_saver/file_saver.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/data/owner_repositories.dart';
import '../../../app/app_controller.dart';
import '../sales_display.dart';
import 'scheduled_reports_page.dart';

enum _Step { form, pending, ready, failed, expired }

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});
  @override
  State<ReportsPage> createState() => _ReportsState();
}

class _ReportsState extends State<ReportsPage> {
  String format = 'PDF';
  String period = 'this_month';
  String? key, error;
  OwnerReportExport? export;
  bool busy = false;
  _Step step = _Step.form;
  ReportFilters? filters;
  ReportLocation? location;
  String? routerId;
  DateTime? from, to;
  bool filtersFailed = false;

  @override
  void initState() {
    super.initState();
    loadFilters();
  }

  Future<void> loadFilters() async {
    try {
      final result = await context
          .read<ReportRepository>()
          .fetchReportFilters();
      if (mounted) setState(() => filters = result);
    } catch (_) {
      if (mounted) setState(() => filtersFailed = true);
    }
  }

  Future<void> chooseDate(bool sw, bool start) async {
    final today = DateUtils.dateOnly(filters!.today);
    final limit = DateTime(from!.year, from!.month, from!.day + 365);
    final picked = await showDatePicker(
      context: context,
      initialDate: start ? from : to,
      currentDate: today,
      firstDate: start ? DateTime(1900) : from!,
      lastDate: start || limit.isAfter(today) ? today : limit,
      helpText: start ? (sw ? 'Kuanzia' : 'From') : (sw ? 'Hadi' : 'To'),
      cancelText: sw ? 'Ghairi' : 'Cancel',
      confirmText: sw ? 'Sawa' : 'Done',
      initialEntryMode: DatePickerEntryMode.calendarOnly,
    );
    if (!mounted || picked == null || picked == (start ? from : to)) return;
    setState(() {
      key = null;
      if (start) {
        from = picked;
        final last = DateTime(picked.year, picked.month, picked.day + 365);
        if (to!.isBefore(picked) || to!.isAfter(last)) to = picked;
      } else {
        to = picked;
      }
    });
  }

  Future<String?> pickOption(Map<String, String> options, String selected) {
    final rows = options.entries.toList();
    return showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: options.length,
          itemBuilder: (_, index) {
            final option = rows[index];
            return ListTile(
              title: Text(option.value),
              selected: selected == option.key,
              trailing: selected == option.key
                  ? const Icon(Icons.check_rounded)
                  : null,
              onTap: () => Navigator.pop(sheet, option.key),
            );
          },
        ),
      ),
    );
  }

  Future<void> choosePeriod(Map<String, String> periods) async {
    final result = await pickOption(periods, period);
    if (!mounted || result == null || result == period) return;
    setState(() {
      if (result == 'custom') {
        final today = DateUtils.dateOnly(filters!.today);
        from ??= DateTime(today.year, today.month);
        to ??= today;
      }
      period = result;
      key = null;
    });
  }

  Future<void> chooseScope(String allLabel, {required bool router}) async {
    final options = router
        ? {'': allLabel, ...location!.routers}
        : {
            '': allLabel,
            for (final site in filters!.locations) site.id: site.name,
          };
    final selected = (router ? routerId : location?.id) ?? '';
    final result = await pickOption(options, selected);
    if (!mounted || result == null || result == selected) return;
    setState(() {
      key = null;
      if (router) {
        routerId = result.isEmpty ? null : result;
      } else {
        location = result.isEmpty
            ? null
            : filters!.locations.firstWhere((site) => site.id == result);
        routerId = null;
      }
    });
  }

  Widget field(
    SalesLayout u,
    String label,
    String value,
    VoidCallback? change, {
    bool date = false,
  }) {
    final editable = step == _Step.form && change != null;
    final row = u.pad(
      u.lane([
        Expanded(child: u.txt(label, 14, u.muted)),
        Expanded(flex: 2, child: u.txt(value, 15, u.ink, bold, TextAlign.end)),
        if (editable) ...[
          u.sp(6),
          u.ico(
            date ? Icons.calendar_today_outlined : Icons.expand_more_rounded,
            date ? 17 : 22,
          ),
        ],
      ]),
      0,
      15,
    );
    return editable ? u.tap(row, busy ? null : change) : row;
  }

  String _newKey() {
    final random = Random.secure();
    return 'report-${List.generate(16, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join()}';
  }

  void review() {
    setState(() {
      if (export != null) key = null;
      export = null;
      step = _Step.form;
      error = null;
    });
  }

  void accept(OwnerReportExport result) {
    if (result.exportId.isEmpty ||
        result.format != format ||
        (export != null && result.exportId != export!.exportId)) {
      throw const OwnerRepositoryException('reportRequestFailed');
    }
    export = result;
    step = switch (result.status) {
      'PENDING' => _Step.pending,
      'READY'
          when result.downloadPath ==
              '/api/v1/owner/reports/exports/${result.exportId}/download' =>
        _Step.ready,
      'EXPIRED' => _Step.expired,
      _ => _Step.failed,
    };
  }

  Future<void> run() async {
    if (busy) return;
    if (step == _Step.failed || step == _Step.expired) {
      review();
      return;
    }
    final repo = context.read<ReportRepository>();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (step == _Step.form) {
        key ??= _newKey();
        final result = await repo.createGuestSalesExport(
          format: format,
          period: period,
          siteId: location?.id,
          routerId: routerId,
          from: period == 'custom'
              ? DateFormat('yyyy-MM-dd').format(from!)
              : null,
          to: period == 'custom' ? DateFormat('yyyy-MM-dd').format(to!) : null,
          idempotencyKey: key!,
        );
        if (mounted) accept(result);
      } else if (step == _Step.pending) {
        final result = await repo.fetchReportExport(export!.exportId);
        if (mounted) accept(result);
      } else {
        final file = export!;
        final bytes = await repo.downloadReportExport(file);
        if (!mounted) return;
        if (bytes.isEmpty) {
          throw const OwnerRepositoryException('reportDownloadFailed');
        }
        await FileSaver.instance.saveFile(
          name: 'WashaSpot-guest-sales-${file.exportId}',
          bytes: bytes,
          fileExtension: format.toLowerCase(),
          mimeType: format == 'CSV' ? MimeType.csv : MimeType.pdf,
        );
      }
    } catch (e) {
      if (!mounted) return;
      if (e is OwnerRepositoryException &&
          e.apiCode == 'IDEMPOTENCY_CONFLICT') {
        key = null;
      }
      final message = e is OwnerRepositoryException
          ? e.messageKey
          : step == _Step.ready
          ? 'reportDownloadFailed'
          : 'reportRequestFailed';
      switch (message) {
        case 'reportExpiredHint':
          step = _Step.expired;
        case 'reportFailed':
          step = _Step.failed;
        case 'reportExportNotReady':
          step = _Step.pending;
        default:
          error = message;
          if (step == _Step.form || message == 'permissionDenied') {
            step = _Step.failed;
          }
      }
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = SalesLayout(context);
    final sw = u.sw;
    final allLocations = u.all;
    final allRouters = u.l('All routers', 'Ruta zote');
    final periods = {
      'today': u.today,
      'last_7_days': u.l('Last 7 days', 'Siku 7 zilizopita'),
      'this_month': u.l('This month', 'Mwezi huu'),
      if (filters != null) 'custom': u.l('Custom dates', 'Tarehe maalum'),
    };
    final form = step == _Step.form,
        pending = step == _Step.pending,
        ready = step == _Step.ready,
        expired = step == _Step.expired,
        csv = format == 'CSV';
    final title = form
        ? u.reports
        : pending
        ? u.l('Preparing report', 'Ripoti inaandaliwa')
        : ready
        ? u.l('Report ready', 'Ripoti iko tayari')
        : expired
        ? u.l('Report expired', 'Muda wa ripoti umeisha')
        : u.l('Export failed', 'Ripoti imeshindikana');
    void close() {
      if (form) {
        Navigator.maybePop(context);
      } else if (!busy) {
        review();
      }
    }

    return u.page(
      title,
      [
        if (form) ...[
          if (context.watch<AppController>().owner?.roles.contains(
                    'ACCOUNT_OWNER',
                  ) ==
                  true &&
              context.read<ScheduleRepository?>() != null) ...[
            u.group([
              u.item(
                Icons.schedule_send_outlined,
                u.l('Scheduled reports', 'Ratiba za ripoti'),
                u.l('Send reports by email', 'Tuma ripoti kwa barua pepe'),
                onTap: busy
                    ? null
                    : () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => const ScheduledReportsPage(),
                        ),
                      ),
              ),
            ]),
            u.gap(14),
          ],
          u.info(
            Icons.insert_chart_outlined_rounded,
            u.sales,
            u.l(
              'Guest payments and refund status',
              'Malipo ya wateja na hali ya marejesho',
            ),
          ),
          u.gap(23),
        ] else ...[
          u.box(
            u.col([
              u.gap(10),
              Center(
                child: u.disc(
                  ready
                      ? Icons.task_alt_rounded
                      : pending
                      ? Icons.schedule
                      : expired
                      ? Icons.timer_off_outlined
                      : Icons.error_outline_rounded,
                  d: 64,
                  r: 32,
                  fill: ready ? u.mint : u.v.warningSurface,
                  tint: ready ? u.accent : u.v.warning,
                ),
              ),
              u.gap(15),
              u.txt(
                '${u.sales}  ·  $format',
                22,
                u.ink,
                heavy,
                TextAlign.center,
              ),
              u.gap(9),
              u.txt(
                error != null
                    ? u.strings.text(error!)
                    : ready
                    ? u.l(
                        'Keep this file private.',
                        'Weka faili hili kwa siri.',
                      )
                    : pending
                    ? u.l(
                        'Check again shortly.',
                        'Angalia tena baada ya muda mfupi.',
                      )
                    : expired
                    ? u.l(
                        'Create a new report to download.',
                        'Andaa ripoti mpya ili kuipakua.',
                      )
                    : u.l(
                        'Review the details and try again.',
                        'Kagua taarifa kisha ujaribu tena.',
                      ),
                15,
                error != null ? u.v.danger : u.muted,
                reg,
                TextAlign.center,
              ),
              u.gap(12),
            ]),
          ),
          u.gap(19),
        ],
        u.h(u.l('Report details', 'Maelezo ya ripoti')),
        u.gap(11),
        u.group([
          field(
            u,
            u.l('Period', 'Kipindi'),
            periods[period]!,
            () => choosePeriod(periods),
          ),
          if (period == 'custom') ...[
            field(
              u,
              u.l('From', 'Kuanzia'),
              DateFormat('dd/MM/yyyy').format(from!),
              () => chooseDate(sw, true),
              date: true,
            ),
            field(
              u,
              u.l('To', 'Hadi'),
              DateFormat('dd/MM/yyyy').format(to!),
              () => chooseDate(sw, false),
              date: true,
            ),
          ],
          field(
            u,
            u.l('Location', 'Eneo'),
            location?.name ?? allLocations,
            filters == null || filters!.locations.isEmpty
                ? null
                : () => chooseScope(allLocations, router: false),
          ),
          if (location != null)
            field(
              u,
              u.l('Router', 'Ruta'),
              location!.routers.isEmpty
                  ? u.l('No routers', 'Hakuna ruta')
                  : location!.routers[routerId] ?? allRouters,
              location!.routers.isEmpty
                  ? null
                  : () => chooseScope(allRouters, router: true),
            ),
          if (form && filtersFailed)
            TextButton.icon(
              onPressed: busy
                  ? null
                  : () {
                      setState(() => filtersFailed = false);
                      loadFilters();
                    },
              icon: const Icon(Icons.refresh_rounded),
              label: Text(u.l('Retry loading locations', 'Pakia maeneo tena')),
            )
          else if (form && filters == null)
            const LinearProgressIndicator(),
          if (!form) field(u, u.l('Format', 'Aina ya faili'), format, null),
        ]),
        if (form) ...[
          u.gap(25),
          u.h(u.l('File format', 'Aina ya faili')),
          u.gap(12),
          u.pick(
            ['CSV', 'PDF'],
            csv ? 0 : 1,
            busy
                ? null
                : (i) => setState(() {
                    final next = i == 0 ? 'CSV' : 'PDF';
                    if (next != format) key = null;
                    format = next;
                  }),
          ),
          u.gap(15),
          u.note(
            Icons.picture_as_pdf_outlined,
            u.l(
              'Choose PDF for printing or CSV for spreadsheets.',
              'Chagua PDF kwa uchapishaji au CSV kwa lahajedwali.',
            ),
          ),
        ],
      ],
      onBack: close,
      actions: [
        u.primary(
          form
              ? u.l('Create report', 'Andaa ripoti')
              : ready
              ? u.l('Download $format', 'Pakua $format')
              : pending
              ? u.check
              : u.l('Review report', 'Kagua ripoti'),
          ic: form
              ? Icons.description_outlined
              : ready
              ? Icons.download_rounded
              : pending
              ? Icons.refresh_rounded
              : Icons.edit_outlined,
          onPressed: run,
          loading: busy,
        ),
        u.secondary(
          form ? u.back : u.l('Back to reports', 'Rudi kwenye ripoti'),
          onPressed: busy ? null : close,
        ),
      ],
    );
  }
}
