part of 'scheduled_reports_page.dart';

class ScheduleEditor extends StatefulWidget {
  const ScheduleEditor({super.key, required this.calendar, this.previous});
  final ReportCalendar calendar;
  final ReportSchedule? previous;
  @override
  State<ScheduleEditor> createState() => _ScheduleEditorState();
}

class _ScheduleEditorState extends State<ScheduleEditor> {
  late String frequency, time, format, type;
  late bool enabled, allSites;
  late final Set<String> sites, recipients;
  bool busy = false;
  String? problem;
  String? lastBody;
  String key = requestKey('schedule');
  @override
  void initState() {
    super.initState();
    final previous = widget.previous;
    final data = widget.calendar;
    frequency = previous?.frequency ?? 'WEEKLY';
    time = previous?.time ?? '08:00';
    format = previous?.format ?? 'PDF';
    type = previous?.type ?? 'GUEST_SALES';
    enabled = previous?.enabled ?? true;
    sites = {...?previous?.sites};
    allSites = sites.isEmpty;
    recipients = previous != null
        ? previous.recipients.toSet()
        : {if (data.recipients.length == 1) data.recipients.single};
  }

  Future<void> save(bool sw, {bool remove = false}) async {
    if (busy) return;

    final data = widget.calendar;
    String label(String en, String kis) => sw ? kis : en;
    final unconfirmed = label(
      'Change unconfirmed. Refresh schedules before retrying.',
      'Haijathibitishwa. Onyesha ratiba upya kabla ya kujaribu tena.',
    );
    final restricted = label('Access restricted', 'Huna ruhusa');
    if (remove) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(label('Delete this schedule?', 'Futa ratiba hii?')),
          content: Text(
            label('Future emails will stop.', 'Barua pepe zitasitishwa.'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(label('Cancel', 'Ghairi')),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(label('Delete', 'Futa')),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
    } else if (recipients.isEmpty ||
        !recipients.every(data.recipients.contains) ||
        recipients.length > 10 ||
        (!allSites && sites.isEmpty) ||
        sites.length > 100 ||
        !sites.every(data.sites.containsKey)) {
      setState(
        () => problem = label(
          'Check locations and select 1–10 verified owners.',
          'Kagua maeneo na uchague wamiliki 1–10 waliothibitishwa.',
        ),
      );
      return;
    }
    final repo = context.read<ScheduleRepository>();
    setState(() {
      busy = true;
      problem = null;
    });
    try {
      if (remove) {
        await repo.remove(widget.previous!);
      } else {
        final body = {
          'frequency': frequency,
          'time': time,
          'enabled': enabled,
          'format': format,
          'report_type': type,
          'site_ids': sites.toList()..sort(),
          'recipients': recipients.toList()..sort(),
        };
        final fingerprint = body.toString();
        if (fingerprint != lastBody) key = requestKey('schedule');
        lastBody = fingerprint;
        await repo.save(body, previous: widget.previous, key: key);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          problem = denied(e) ? restricted : unconfirmed;
        });
      }
    }
  }

  Widget choice(
    SalesLayout u,
    String label,
    String value,
    Set<String> selected,
  ) {
    return Material(
      type: MaterialType.transparency,
      child: CheckboxListTile(
        value: selected.contains(value),
        controlAffinity: ListTileControlAffinity.leading,
        contentPadding: EdgeInsets.zero,
        title: u.txt(label, 15, u.ink),
        onChanged: (on) => setState(() {
          if (on == true) {
            selected.add(value);
            if (selected == sites) allSites = false;
          } else {
            selected.remove(value);
          }
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final u = SalesLayout(context);
    final data = widget.calendar;
    final sw = u.sw;
    final editing = widget.previous != null;
    final parts = time.split(':');
    return PopScope(
      canPop: !busy,
      child: AbsorbPointer(
        absorbing: busy,
        child: u.page(
          editing ? u.l('Edit schedule', 'Hariri ratiba') : u.create,
          [
            u.box(
              u.col([
                u.dropdown(
                  u.l('Report', 'Ripoti'),
                  type,
                  {
                    for (final item in [
                      'GUEST_SALES',
                      'VOUCHER',
                      'MOBILE_MONEY',
                    ])
                      item: u.report(item),
                  },
                  (v) => setState(() => type = v!),
                  icon: Icons.bar_chart_rounded,
                ),
                u.pick(
                  ['PDF', 'CSV'],
                  format == 'PDF' ? 0 : 1,
                  (i) => setState(() => format = i == 0 ? 'PDF' : 'CSV'),
                ),
              ]),
            ),
            u.gap(17),
            u.h(u.l('Delivery', 'Utumaji')),
            u.gap(10),
            u.box(
              u.col([
                u.dropdown(
                  u.l('Repeat', 'Rudia'),
                  frequency,
                  {
                    for (final f in ['DAILY', 'WEEKLY', 'MONTHLY'])
                      f: u.frequency(f),
                  },
                  (v) => setState(() => frequency = v!),
                  icon: Icons.event_repeat_rounded,
                ),
                u.lane([
                  Expanded(
                    child: u.txt(u.l('Send at', 'Tuma saa'), 15, u.ink, bold),
                  ),
                  for (final i in [0, 1]) ...[
                    if (i == 1) u.txt(' : ', 18, u.ink, bold),
                    DropdownButton<String>(
                      value: parts[i],
                      items: [
                        for (int n = 0; n < (i == 0 ? 24 : 60); n++)
                          DropdownMenuItem(
                            value: n.toString().padLeft(2, '0'),
                            child: Text(n.toString().padLeft(2, '0')),
                          ),
                      ],
                      onChanged: (v) => setState(() {
                        parts[i] = v!;
                        time = parts.join(':');
                      }),
                    ),
                  ],
                ]),
                u.gap(8),
                u.note(
                  Icons.public_rounded,
                  data.timezone.replaceAll('_', ' '),
                ),
                u.gap(12),
                u.line(),
                u.gap(9),
                u.txt(
                  switch (frequency) {
                    'DAILY' => u.l('Previous day', 'Siku iliyopita'),
                    'WEEKLY' => u.l(
                      'Previous week · Mon–Sun',
                      'Wiki iliyopita · Jumatatu–Jumapili',
                    ),
                    _ => u.l('Previous month', 'Mwezi uliopita'),
                  },
                  14,
                  u.muted,
                ),
              ]),
            ),
            u.gap(17),
            u.h(u.l('Locations', 'Maeneo')),
            u.gap(10),
            u.group([
              Material(
                type: MaterialType.transparency,
                child: CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: u.txt(u.all, 15, u.ink, bold),
                  value: allSites,
                  onChanged: (v) => setState(() {
                    allSites = v!;
                    sites.clear();
                  }),
                ),
              ),
              for (final id in {...data.sites.keys, ...sites})
                choice(
                  u,
                  data.sites[id] ??
                      u.l('Location unavailable', 'Eneo halipatikani'),
                  id,
                  sites,
                ),
            ]),
            u.gap(17),
            u.h(u.l('Verified owners', 'Wamiliki waliothibitishwa')),
            u.gap(10),
            u.group([
              for (final email in {...data.recipients, ...recipients})
                choice(
                  u,
                  data.recipients.contains(email)
                      ? email
                      : '$email · ${u.l('Unavailable', 'Haipatikani')}',
                  email,
                  recipients,
                ),
            ]),
            u.gap(14),
            u.group([
              Material(
                type: MaterialType.transparency,
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: enabled,
                  onChanged: (v) => setState(() => enabled = v),
                  title: u.txt(
                    u.l('Schedule active', 'Ratiba inatumika'),
                    16,
                    u.ink,
                    bold,
                  ),
                ),
              ),
            ]),
            if (editing)
              TextButton(
                onPressed: () => save(sw, remove: true),
                child: u.txt(
                  u.l('Delete schedule', 'Futa ratiba'),
                  15,
                  u.v.danger,
                  bold,
                ),
              ),
          ],
          onBack: () => Navigator.maybePop(context),
          actions: [
            if (problem != null) u.pad(u.txt(problem!, 14, u.v.danger), 0, 9),
            u.primary(
              u.l('Save schedule', 'Hifadhi ratiba'),
              onPressed: () => save(sw),
              loading: busy,
              ic: Icons.check_rounded,
            ),
          ],
        ),
      ),
    );
  }
}
