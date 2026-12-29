import '../../sites/location_layout.dart';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../core/data/owner_repositories.dart';

/// PAGE 34 and its inline STATE 34A. Filter the site inventory by router.
class ActiveCustomersPage extends StatefulWidget {
  const ActiveCustomersPage({super.key, required this.router});

  final RouterSummary router;

  @override
  State<ActiveCustomersPage> createState() => _ActiveCustomersPageState();
}

class _ActiveCustomersPageState extends State<ActiveCustomersPage> {
  late Future<List<OwnerSession>> _sessions;
  int _limit = 5;
  String? _method;
  bool _todayOnly = false;

  @override
  void initState() {
    super.initState();
    _todayOnly = context.read<DashboardRepository>() is FixtureOwnerRepository;
    _load();
  }

  void _load() {
    _sessions = context.read<DashboardRepository>().fetchActiveSessions(
      siteId: widget.router.siteId,
    );
  }

  void _refresh() => setState(_load);

  Future<void> _chooseFilters() async {
    final strings = AppStrings.read(context);
    final selection = await showModalBottomSheet<(bool, String?)>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.text('filterSessions'),
                  style: Theme.of(sheetContext).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                ListTile(
                  title: Text(strings.text('allActiveSessions')),
                  onTap: () => Navigator.pop(sheetContext, (false, _method)),
                ),
                ListTile(
                  title: Text(strings.text('today')),
                  onTap: () => Navigator.pop(sheetContext, (true, _method)),
                ),
                const Divider(),
                ListTile(
                  title: Text(strings.text('allAccessMethods')),
                  onTap: () => Navigator.pop(sheetContext, (_todayOnly, null)),
                ),
                ListTile(
                  title: Text(strings.text('sessionOnlinePayment')),
                  onTap: () =>
                      Navigator.pop(sheetContext, (_todayOnly, 'MOBILE_MONEY')),
                ),
                ListTile(
                  title: Text(strings.text('sessionVoucher')),
                  onTap: () =>
                      Navigator.pop(sheetContext, (_todayOnly, 'VOUCHER')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (!mounted || selection == null) return;
    setState(() {
      _todayOnly = selection.$1;
      _limit = 5;
      _method = selection.$2;
    });
  }

  String _name(OwnerSession item) {
    final id = item.sessionId;
    return 'G-${id.split("-").last.length > 6 ? id.substring(id.length - 6).toUpperCase() : id.split("-").last}';
  }

  String _duration(OwnerSession item, LocationLayout u) {
    final s = item.durationSeconds;
    if (s == null || s <= 0) return item.passName ?? u.unavailable;
    if (s % 86400 == 0) {
      return u.l(
        s == 86400 ? '1 day' : '${s ~/ 86400} days',
        'Siku ${s ~/ 86400}',
      );
    }
    if (s % 3600 == 0) {
      return u.l(
        s == 3600 ? '1 hour' : '${s ~/ 3600} hours',
        'Saa ${s ~/ 3600}',
      );
    }
    return u.l('${s ~/ 60} min', 'Dakika ${s ~/ 60}');
  }

  String _methodName(OwnerSession item, LocationLayout u) =>
      switch (item.paymentMethod) {
        'VOUCHER' => u.l('Voucher', 'Vocha'),
        'MOBILE_MONEY' => u.l('Mobile money', 'Simu'),
        'SETUP' => u.l('Setup pass', 'Vocha ya majaribio'),
        _ => u.unavailable,
      };
  String _usage(OwnerSession item) {
    if (item.bytesIn == null || item.bytesOut == null) return '—';
    var amount = (item.bytesIn! + item.bytesOut!).toDouble();
    var unit = 0;
    while (amount >= 1024 && unit < 4) {
      amount /= 1024;
      unit++;
    }
    return '${amount.toStringAsFixed(amount < 10 && amount != amount.round() ? 1 : 0)} ${["B", "KB", "MB", "GB", "TB"][unit]}';
  }

  bool _matches(OwnerSession item) {
    final router = widget.router;
    return (router.siteId == null || item.siteId == router.siteId) &&
        (router.routerId == null ||
            router.routerId == item.routerId ||
            router.routerId!.startsWith('fixture-') &&
                context.read<DashboardRepository>() is FixtureOwnerRepository);
  }

  void _open(OwnerSession selected) {
    final repository = context.read<DashboardRepository>();
    Future<OwnerSession>? future;
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (ctx, update) {
          final u = LocationLayout(ctx), router = widget.router;
          return FutureBuilder<OwnerSession>(
            future: future ??= repository.fetchSessionDetail(
              selected.sessionId,
            ),
            builder: (context, snapshot) {
              final item = snapshot.data;
              final active =
                  item != null &&
                  item.status == 'ACTIVE' &&
                  item.expiresAt?.isAfter(DateTime.now()) != false;
              return u.sheet(u.l('Session details', 'Maelezo ya muunganisho'), [
                if (snapshot.connectionState != ConnectionState.done)
                  const Center(child: CircularProgressIndicator())
                else if (item == null ||
                    item.sessionId != selected.sessionId ||
                    !_matches(item)) ...[
                  u.txt(u.strings.text('sessionDetailFailed')),
                  u.error(
                    snapshot.error ??
                        const OwnerRepositoryException('invalidApiResponse'),
                    retryAction: () => update(
                      () => future = repository.fetchSessionDetail(
                        selected.sessionId,
                      ),
                    ),
                  ),
                ] else ...[
                  u.lane([
                    Expanded(child: u.txt(_name(item), 18, u.ink, bold)),
                    u.badge(
                      active ? u.online : u.l('Ended', 'Umeisha'),
                      type: active ? 0 : 1,
                    ),
                  ]),
                  u.gap(12),
                  u.group([
                    u.detail(
                      u.l('Location', 'Eneo'),
                      router.siteId == null ? u.unavailable : router.site,
                    ),
                    u.detail(
                      u.l('Router', 'Ruta'),
                      router.routerId == null ? u.unavailable : router.name,
                    ),
                    u.detail(
                      u.l('Wi-Fi pass', 'Kifurushi'),
                      _duration(item, u),
                    ),
                    u.detail(
                      u.l('Access method', 'Njia ya kuingia'),
                      _methodName(item, u),
                    ),
                    u.detail(u.l('Usage', 'Matumizi'), _usage(item)),
                    u.detail(u.l('Ends at', 'Mwisho'), u.clock(item.expiresAt)),
                  ]),
                ],
                u.gap(20),
                u.primary(
                  u.l('Done', 'Maliza'),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ]);
            },
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final u = LocationLayout(context),
        t = AppStrings.of(context).text,
        router = widget.router;
    return FutureBuilder<List<OwnerSession>>(
      future: _sessions,
      builder: (context, snapshot) {
        final now = DateTime.now();
        final sessions = (snapshot.data ?? const <OwnerSession>[])
            .where(
              (item) =>
                  _matches(item) &&
                  item.status == 'ACTIVE' &&
                  item.expiresAt?.isAfter(now) != false &&
                  (_method == null || item.paymentMethod == _method) &&
                  (!_todayOnly ||
                      DateUtils.isSameDay(item.startedAt?.toLocal(), now)),
            )
            .toList();
        return u.page(
          u.connected,
          [
            u.contextRow(
              router.siteId == null
                  ? t('allSites')
                  : '${router.site}  ·  ${router.name}',
            ),
            u.gap(16),
            if (snapshot.connectionState != ConnectionState.done)
              const Center(child: CircularProgressIndicator())
            else if (snapshot.hasError)
              u.error(snapshot.error, retryAction: _refresh)
            else ...[
              u.tap(
                u.box(
                  u.lane([
                    u.disc(Icons.people_alt_outlined, d: 42, fill: u.surface),
                    u.sp(12),
                    Expanded(
                      child: u.txt(
                        u.l(
                          '${sessions.length} online now',
                          '${sessions.length} mtandaoni',
                        ),
                        18,
                        u.ink,
                        heavy,
                      ),
                    ),
                    u.ico(Icons.tune_rounded, 23),
                  ]),
                  fill: u.mint,
                  y: 14,
                ),
                _chooseFilters,
                label: t('filterByStatus'),
              ),
              u.gap(22),
              u.h(u.l('Active sessions', 'Miunganisho hai')),
              u.gap(12),
              if (sessions.isEmpty)
                u.txt(t('noActiveSessions'))
              else
                u.group([
                  for (final item in sessions.take(_limit))
                    u.item(
                      item.paymentMethod == 'VOUCHER'
                          ? Icons.confirmation_number_outlined
                          : Icons.phone_android_rounded,
                      _name(item),
                      '${_methodName(item, u)}  ·  ${_duration(item, u)}',
                      status: _usage(item),
                      level: item.bytesIn == null ? 1 : 0,
                      onTap: () => _open(item),
                    ),
                ]),
            ],
          ],
          actions: [
            if (sessions.length > _limit)
              u.secondary(
                u.l('Load more', 'Onyesha zaidi'),
                onPressed: () => setState(() => _limit += 5),
              )
            else if (snapshot.hasData)
              u.secondary(u.l('Refresh', 'Onyesha upya'), onPressed: _refresh),
          ],
        );
      },
    );
  }
}
