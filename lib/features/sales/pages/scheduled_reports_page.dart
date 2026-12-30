import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/data/owner_repositories.dart';
import '../sales_display.dart';

part 'schedule_editor.dart';

extension _ScheduleLabels on SalesLayout {
  String get scheduled => l('Scheduled reports', 'Ratiba za ripoti');
  String get create => l('New schedule', 'Ratiba mpya');
  String frequency(String key) => switch (key) {
    'DAILY' => l('Every day', 'Kila siku'),
    'WEEKLY' => l('Every Monday', 'Kila Jumatatu'),
    'MONTHLY' => l('First of the month', 'Kila tarehe moja'),
    _ => none,
  };
  String report(String key) => switch (key) {
    'GUEST_SALES' => sales,
    'VOUCHER' => l('Voucher sales', 'Mauzo ya vocha'),
    'MOBILE_MONEY' => l('Mobile money', 'Malipo kwa simu'),
    _ => none,
  };
  String delivery(String key) => switch (key) {
    'SENT' => l('Sent', 'Imetumwa'),
    'FAILED' => l('Failed', 'Imeshindikana'),
    'PENDING' || 'QUEUED' => l('Queued', 'Inasubiri'),
    'SENDING' => l('Sending', 'Inatumwa'),
    'SKIPPED' => l('Skipped', 'Imerukwa'),
    _ => l('Unconfirmed', 'Haijathibitishwa'),
  };
}

class ScheduledReportsPage extends StatefulWidget {
  const ScheduledReportsPage({super.key});
  @override
  State<ScheduledReportsPage> createState() => _ScheduledReportsState();
}

class _ScheduledReportsState extends State<ScheduledReportsPage> {
  ReportCalendar? calendar;
  bool busy = true;
  Object? error;
  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload({ReportDelivery? retry}) async {
    setState(() {
      busy = true;
      error = null;
    });
    final repo = context.read<ScheduleRepository>();
    try {
      if (retry != null) await repo.retry(retry);
      final data = await repo.fetch();
      if (mounted) {
        setState(() {
          calendar = data;
          busy = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          error = e;
          busy = false;
          calendar = null;
        });
      }
    }
  }

  Future<void> edit([ReportSchedule? schedule]) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ScheduleEditor(calendar: calendar!, previous: schedule),
      ),
    );
    if (mounted && result == true) await reload();
  }

  @override
  Widget build(BuildContext context) {
    final u = SalesLayout(context);
    final data = calendar;
    if (busy) {
      return u.page(u.scheduled, [
        u.gap(90),
        const Center(child: CircularProgressIndicator()),
      ]);
    }
    if (data == null) {
      return u.page(u.scheduled, [
        u.error(error, retryAction: denied(error) ? null : reload),
      ]);
    }
    return u.page(
      u.scheduled,
      [
        if (data.schedules.isEmpty && data.recipients.isNotEmpty)
          u.info(
            Icons.schedule_send_outlined,
            u.l('No schedules yet', 'Hakuna ratiba'),
            u.l('Get your sales by email.', 'Pokea mauzo yako kwa barua pepe.'),
          )
        else if (data.schedules.isNotEmpty) ...[
          u.note(Icons.public_rounded, data.timezone.replaceAll('_', ' ')),
          u.gap(14),
          for (final schedule in data.schedules) ...[
            u.tap(
              u.box(
                u.col([
                  u.lane([
                    u.disc(Icons.event_repeat_rounded, d: 42),
                    u.sp(10),
                    Expanded(
                      child: u.col([
                        u.fit(u.txt(u.report(schedule.type), 17, u.ink, heavy)),
                        u.gap(3),
                        u.fit(
                          u.txt(
                            '${u.frequency(schedule.frequency)} · ${schedule.time}',
                            14,
                            u.muted,
                          ),
                        ),
                      ]),
                    ),
                    u.sp(6),
                    u.badge(
                      schedule.enabled
                          ? u.l('Active', 'Hai')
                          : u.l('Paused', 'Imesitishwa'),
                      type: schedule.enabled ? 0 : 1,
                    ),
                  ]),
                  u.gap(15),
                  u.line(),
                  u.gap(12),
                  u.lane([
                    Expanded(
                      child: u.txt(
                        schedule.sites.isEmpty
                            ? u.all
                            : schedule.sites
                                  .map((id) => data.sites[id] ?? u.none)
                                  .join(', '),
                        14,
                        u.muted,
                      ),
                    ),
                    u.sp(8),
                    u.txt(schedule.format, 14, u.accent, bold),
                  ]),
                  u.gap(7),
                  u.txt(schedule.recipients.join(', '), 14, u.ink, reg),
                  if (schedule.enabled && schedule.next != null) ...[
                    u.gap(9),
                    u.note(
                      Icons.schedule_rounded,
                      u.l(
                        'Next · ${schedule.next}',
                        'Ijayo · ${schedule.next}',
                      ),
                    ),
                  ],
                  u.gap(9),
                  u.lane([
                    const Spacer(),
                    u.ico(Icons.edit_outlined, 17),
                    u.sp(5),
                    u.txt(
                      u.l('Edit schedule', 'Hariri ratiba'),
                      14,
                      u.accent,
                      bold,
                    ),
                  ]),
                ]),
              ),
              () => edit(schedule),
            ),
            u.gap(13),
          ],
        ],
        if (data.recipients.isEmpty)
          u.banner(
            Icons.mark_email_unread_outlined,
            u.l('No recipients', 'Hakuna wapokeaji'),
            u.l(
              'Add an email address to an active owner account.',
              'Ongeza barua pepe kwenye akaunti hai ya mmiliki.',
            ),
            warn: true,
          ),
        if (data.deliveries.isNotEmpty) ...[
          u.gap(12),
          u.h(u.l('Recent deliveries', 'Ripoti za karibuni')),
          u.gap(10),
          u.group([for (final row in data.deliveries) delivery(u, data, row)]),
        ],
      ],
      actions: [
        if (data.recipients.isNotEmpty)
          u.primary(u.create, ic: Icons.add_rounded, onPressed: () => edit()),
      ],
      trailing: IconButton(
        tooltip: u.l('Refresh', 'Onyesha upya'),
        onPressed: reload,
        icon: u.ico(Icons.refresh_rounded, 24),
      ),
    );
  }

  Widget delivery(SalesLayout u, ReportCalendar data, ReportDelivery row) {
    final canRetry =
        row.status == 'FAILED' &&
        data.schedules.any(
          (s) =>
              s.id == row.scheduleId && s.enabled && s.version == row.version,
        );
    return u.col([
      u.item(
        Icons.mail_outline_rounded,
        row.email,
        DateFormat('dd/MM/yyyy  HH:mm').format(row.date),
        arrow: false,
        status: u.delivery(row.status),
        level: row.status == 'SENT'
            ? 0
            : row.status == 'FAILED'
            ? 2
            : 1,
      ),
      if (canRetry)
        u.secondary(
          u.l('Retry delivery', 'Tuma tena'),
          onPressed: () => reload(retry: row),
        ),
    ]);
  }
}
