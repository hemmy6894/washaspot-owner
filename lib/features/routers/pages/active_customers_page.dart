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

/// PAGE 34 and its inline STATE 34A. Sessions are site-scoped when a site ID
/// is available; the API does not attribute a session to an individual router.
class ActiveCustomersPage extends StatefulWidget {
  const ActiveCustomersPage({super.key, required this.router});

  final RouterSummary router;

  @override
  State<ActiveCustomersPage> createState() => _ActiveCustomersPageState();
}

class _ActiveCustomersPageState extends State<ActiveCustomersPage> {
  late Future<List<OwnerSession>> _sessions;
  Future<({OwnerSession? session, Object? error})>? _detail;
  String? _selectedId;
  String? _selectedName;
  OwnerSession? _firstVisibleSession;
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

  void _open(OwnerSession session) {
    setState(() {
      _selectedId = session.sessionId;
      _selectedName = _guestName(session, AppStrings.read(context));
      _detail = _readDetail(session.sessionId);
    });
  }

  void _closeDetail() => setState(() {
    _selectedId = null;
    _selectedName = null;
    _detail = null;
  });

  Future<({OwnerSession? session, Object? error})> _readDetail(
    String id,
  ) async {
    try {
      final session = await context
          .read<DashboardRepository>()
          .fetchSessionDetail(id);
      return (session: session, error: null);
    } catch (error) {
      return (session: null, error: error);
    }
  }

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
      _method = selection.$2;
    });
  }

  String _guestName(OwnerSession session, AppStrings strings) {
    final id = session.sessionId;
    if (id.startsWith('fixture-session-')) {
      return '${strings.text('guestSession')} G-${id.split('-').last}';
    }
    return '${strings.text('guestSession')} ${id.length > 8 ? id.substring(0, 8) : id}';
  }

  String _expiry(OwnerSession session, AppStrings strings) {
    final expiry = session.expiresAt?.toLocal();
    if (expiry == null) return strings.text('notReported');
    final time = MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(expiry));
    final end = '${strings.text('endsAt')} $time';
    final passName = switch (session.passName) {
      '12-hour pass' => strings.text('twelveHourPass'),
      '24-hour pass' => strings.text('twentyFourHourPass'),
      _ => session.passName,
    };
    return passName == null ? end : '$passName · $end';
  }

  String _methodLabel(OwnerSession session, AppStrings strings) =>
      switch (session.paymentMethod) {
        'MOBILE_MONEY' => strings.text('sessionOnlinePayment'),
        'VOUCHER' => strings.text('sessionVoucher'),
        _ => strings.text('notReported'),
      };

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final selected = _selectedId != null;
    return PopScope(
      canPop: !selected,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && selected) _closeDetail();
      },
      child: Scaffold(
        appBar: OwnerAppBar(
          title: selected ? _selectedName! : strings.text('activeCustomers'),
          showDivider: true,
          leading: selected
              ? IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: _closeDetail,
                )
              : null,
        ),
        bottomNavigationBar: OwnerBottomNavigation(
          selectedIndex: 1,
          hasAccess: context.watch<AppController>().hasSubscriptionAccess,
          onDestinationSelected: (index) {
            final app = context.read<AppController>();
            Navigator.of(context).popUntil((route) => route.isFirst);
            app.requestTab(index);
          },
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: selected
                    ? _detailBody(strings, theme)
                    : _listBody(strings, theme),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
                child: Column(
                  children: selected
                      ? [
                          PrimaryButton(
                            label: strings.text('backToActiveCustomers'),
                            onPressed: _closeDetail,
                          ),
                        ]
                      : [
                          PrimaryButton(
                            label: strings.text('filterSessions'),
                            onPressed: _chooseFilters,
                          ),
                          SecondaryTextButton(
                            label: strings.text('viewSessionDetails'),
                            onPressed: () {
                              final session = _firstVisibleSession;
                              if (session != null) _open(session);
                            },
                          ),
                        ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _listBody(AppStrings strings, ThemeData theme) => ListView(
    padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
    children: [
      Text(
        context.read<DashboardRepository>() is FixtureOwnerRepository
            ? '${widget.router.name} · ${strings.text('updatedOneMinute')}'
            : '${widget.router.site.isEmpty ? strings.text('allSites') : widget.router.site} · ${strings.text('activeNow')}',
        style: theme.textTheme.bodySmall,
      ),
      const SizedBox(height: 18),
      Row(
        children: [
          _pill(
            widget.router.siteId == null
                ? strings.text('allSites')
                : widget.router.site,
            theme,
            selected: true,
          ),
          const SizedBox(width: 8),
          _pill(
            strings.text(_todayOnly ? 'today' : 'allActiveSessions'),
            theme,
          ),
        ],
      ),
      const SizedBox(height: 18),
      if (widget.router.siteId == null) ...[
        Text(
          strings.text('ownerWideSessionPreview'),
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
      ],
      FutureBuilder<List<OwnerSession>>(
        future: _sessions,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            );
          }
          if (snapshot.hasError) {
            final error = snapshot.error;
            final key = error is OwnerRepositoryException
                ? error.messageKey
                : 'sessionPreviewFailed';
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NoticeCard(
                  title: strings.text(key),
                  message: strings.text('sessionPreviewFailed'),
                  color: theme.colorScheme.error,
                  surface: context.ownerColors.dangerSurface,
                ),
                TextButton(
                  onPressed: _refresh,
                  child: Text(strings.text('retry')),
                ),
              ],
            );
          }
          final now = DateTime.now();
          final sessions = (snapshot.data ?? const <OwnerSession>[]).where((s) {
            if (_method != null && s.paymentMethod != _method) return false;
            if (_todayOnly && s.startedAt != null) {
              final date = s.startedAt!.toLocal();
              return date.year == now.year &&
                  date.month == now.month &&
                  date.day == now.day;
            }
            return true;
          }).toList();
          _firstVisibleSession = sessions.firstOrNull;
          if (sessions.isEmpty) return Text(strings.text('noActiveSessions'));
          return Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              border: Border.all(color: theme.colorScheme.outline),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                for (var i = 0; i < sessions.length; i++) ...[
                  if (i > 0)
                    Divider(height: 1, color: theme.colorScheme.outline),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _open(sessions[i]),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 8, 12, 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _guestName(sessions[i], strings),
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _expiry(sessions[i], strings),
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right, size: 20),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
      const SizedBox(height: 12),
      Text(
        strings.text('siteSessionsNotRouter'),
        style: theme.textTheme.bodySmall,
      ),
    ],
  );

  Widget _detailBody(AppStrings strings, ThemeData theme) =>
      FutureBuilder<({OwnerSession? session, Object? error})>(
        future: _detail,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.data?.error != null) {
            final error = snapshot.data!.error;
            final key = error is OwnerRepositoryException
                ? error.messageKey
                : 'sessionPreviewFailed';
            return ListView(
              padding: const EdgeInsets.all(18),
              children: [
                NoticeCard(
                  title: strings.text(key),
                  message: strings.text('sessionDetailFailed'),
                  color: theme.colorScheme.error,
                  surface: context.ownerColors.dangerSurface,
                ),
                TextButton(
                  onPressed: () {
                    setState(() => _detail = _readDetail(_selectedId!));
                  },
                  child: Text(strings.text('retry')),
                ),
              ],
            );
          }
          final session = snapshot.data!.session!;
          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
            children: [
              Text(
                '${widget.router.name} · ${strings.text('readOnly')}',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 22),
              NoticeCard(
                title: strings.text(switch (session.status) {
                  'ACTIVE' => 'activeSession',
                  'EXPIRED' => 'expired',
                  'DISCONNECTED' => 'disconnectedSession',
                  _ => 'status',
                }),
                message: _expiry(session, strings),
                color: session.status == 'ACTIVE'
                    ? context.ownerColors.success
                    : context.ownerColors.warning,
                surface: session.status == 'ACTIVE'
                    ? context.ownerColors.successSurface
                    : context.ownerColors.warningSurface,
                showAccentBar: true,
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  border: Border.all(color: theme.colorScheme.outline),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.text('accessMethod'),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _methodLabel(session, strings),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      );

  Widget _pill(String label, ThemeData theme, {bool selected = false}) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? theme.colorScheme.surfaceContainerHighest
              : theme.colorScheme.surface,
          border: selected
              ? null
              : Border.all(color: theme.colorScheme.outline),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: selected ? context.ownerColors.accent : null,
            fontWeight: selected ? FontWeight.w700 : null,
          ),
        ),
      );
}
