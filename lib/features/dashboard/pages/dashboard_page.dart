import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_controller.dart';
import '../../../app/app_strings.dart';
import '../../../app/washaspot_theme.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/owner_layout.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/owner_bottom_navigation.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/section_heading.dart';
import '../../routers/pages/router_detail_page.dart';
import '../../subscription/widgets/renewal_payment_sheet.dart';
import '../../settings/pages/owner_settings_page.dart';
import '../../sites/pages/sites_page.dart';
import '../../../shared/widgets/owner_navigation.dart';
import '../../sites/pages/add_location_page.dart';
import '../../plans/pages/create_wifi_plan_page.dart';
import '../../plans/pages/wifi_plans_page.dart';
import '../../plans/pages/voucher_batches_page.dart';
import '../../sales/pages/sales_page.dart';

class DashboardShell extends StatefulWidget {
  const DashboardShell({super.key});

  @override
  State<DashboardShell> createState() => _DashboardShellState();
}

class _DashboardShellState extends State<DashboardShell> {
  int _selectedIndex = 0;
  int _homeVisits = 0;
  AppController? _appController;
  int _observedHomeRefreshVersion = 0;
  int _observedLocationsRefreshVersion = 0;
  int _observedNavigationRequestVersion = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final app = context.read<AppController>();
    if (identical(_appController, app)) {
      return;
    }
    _appController?.removeListener(_handleAppChange);
    _appController = app;
    _observedHomeRefreshVersion = app.homeRefreshVersion;
    _observedLocationsRefreshVersion = app.locationsRefreshVersion;
    _observedNavigationRequestVersion = app.navigationRequestVersion;
    app.addListener(_handleAppChange);
  }

  void _handleAppChange() {
    final app = _appController;
    if (!mounted || app == null) {
      return;
    }
    if (app.navigationRequestVersion != _observedNavigationRequestVersion) {
      _observedNavigationRequestVersion = app.navigationRequestVersion;
      _selectTab(app.requestedTabIndex);
    } else if (app.locationsRefreshVersion !=
        _observedLocationsRefreshVersion) {
      _observedLocationsRefreshVersion = app.locationsRefreshVersion;
      setState(() => _selectedIndex = 1);
    } else if (app.homeRefreshVersion != _observedHomeRefreshVersion) {
      _observedHomeRefreshVersion = app.homeRefreshVersion;
      setState(() => _selectedIndex = 0);
    }
  }

  void _selectTab(int index) {
    setState(() {
      _selectedIndex = index;
      if (index == 0) _homeVisits++;
    });
  }

  @override
  void dispose() {
    _appController?.removeListener(_handleAppChange);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final hasAccess = app.hasSubscriptionAccess;
    final pages = [
      DashboardPage(key: ValueKey((app.homeRefreshVersion, _homeVisits))),
      if (hasAccess)
        SitesPage(key: ValueKey(app.locationsRefreshVersion))
      else
        const _SubscriptionLockedTab(),
      if (hasAccess) const WiFiPlansPage() else const _SubscriptionLockedTab(),
      if (hasAccess && _selectedIndex == 3)
        const SalesPage()
      else
        const _SubscriptionLockedTab(),
      if (hasAccess)
        const OwnerSettingsPage()
      else
        const _SubscriptionLockedTab(),
    ];
    final selectedIndex =
        !hasAccess && _selectedIndex != 0 && _selectedIndex != 4
        ? 0
        : _selectedIndex;
    return Scaffold(
      body: IndexedStack(index: selectedIndex, children: pages),
      bottomNavigationBar: selectedIndex <= 1 || selectedIndex == 3
          ? OwnerNavigation(context)
                .buildBar(hasAccess, _selectTab, selectedIndex)
          : OwnerBottomNavigation(
              selectedIndex: selectedIndex,
              hasAccess: hasAccess,
              onDestinationSelected: _selectTab,
            ),
    );
  }
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _SubscriptionLockedTab extends StatelessWidget {
  const _SubscriptionLockedTab();

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              strings.text('managementLocked'),
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            NoticeCard(
              title: strings.text('paymentRequiredTitle'),
              message: strings.text('paymentRequiredBody'),
              color: context.ownerColors.warning,
              surface: context.ownerColors.warningSurface,
              icon: Icons.lock_outline_rounded,
            ),
            const Spacer(),
            Center(
              child: TextButton(
                onPressed: () async {
                  try {
                    await context.read<AuthRepository>().signOut();
                  } finally {
                    if (context.mounted) {
                      context.read<AppController>().signOut();
                    }
                  }
                },
                child: Text(strings.text('signOut')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardPageState extends State<DashboardPage> {
  late Future<DashboardSnapshot> _dashboard;
  String? _expandedMetric;
  int _loadVersion = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final app = context.read<AppController>();
    final owner = app.owner!;
    final version = ++_loadVersion;
    final request = context.read<DashboardRepository>().fetchDashboard(owner);
    _dashboard = request.then((snapshot) {
      if (mounted && version == _loadVersion && app.owner == owner) {
        app.setSubscriptionStatus(snapshot.subscriptionStatus);
      }
      return snapshot;
    });
  }

  Future<void> _refresh() async {
    setState(_load);
    try {
      await _dashboard;
    } catch (_) {
      // The FutureBuilder below renders the retry action.
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return FutureBuilder<DashboardSnapshot>(
      future: _dashboard,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _DashboardStatePage(
            title: strings.text('dashboard'),
            message: strings.text('retry'),
            action: PrimaryButton(
              label: strings.text('retry'),
              onPressed: () => setState(_load),
            ),
          );
        }
        if (!snapshot.hasData) {
          return _DashboardStatePage(
            title: strings.text('dashboard'),
            message: strings.text('loading'),
            action: const SizedBox.square(
              dimension: 28,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: _refresh,
          child: _DashboardContent(
            snapshot: snapshot.data!,
            expandedMetric: _expandedMetric,
            onRefresh: _refresh,
            onExpand: (metric) => setState(
              () => _expandedMetric = _expandedMetric == metric ? null : metric,
            ),
          ),
        );
      },
    );
  }
}

// Restricted members can read assigned sales without configuring a network.
bool _canManageSites(OwnerProfile owner) =>
    !owner.roles.contains('SALES_AGENT') ||
    owner.roles.contains('ACCOUNT_OWNER') ||
    owner.roles.contains('NETWORK_OPERATOR');

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({
    required this.snapshot,
    required this.expandedMetric,
    required this.onExpand,
    required this.onRefresh,
  });

  final DashboardSnapshot snapshot;
  final String? expandedMetric;
  final ValueChanged<String> onExpand;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final expired =
        !snapshot.hasActiveSubscription || app.isSubscriptionExpired;
    final first =
        !expired &&
        _canManageSites(snapshot.owner) &&
        !(snapshot.setupComplete ?? app.isSetupComplete);
    final step = switch (snapshot.nextSetupStep) {
      'ADD_LOCATION' => 0,
      'CONNECT_AND_VERIFY_ROUTER' => 1,
      'PUBLISH_FIRST_WIFI_PASS' => 2,
      _ => app.setupStep.clamp(0, 2),
    };
    return _DashboardLayout(context, this, expired, step).home(first);
  }

  Future<void> continueSetup(BuildContext context, int step) async {
    final app = context.read<AppController>();
    if (step == 1) {
      app.requestTab(1);
      return;
    }
    final result = await Navigator.of(context).push<Object?>(
      MaterialPageRoute<Object?>(
        builder: (_) =>
            step == 0 ? const AddLocationPage() : const CreateWiFiPlanPage(),
      ),
    );
    if (!context.mounted) return;
    if (result == true && step == 0) {
      if (snapshot.nextSetupStep == null && app.setupStep == 0) {
        await app.completeSetupStep();
      }
      app.openLocationsAfterSave();
    }
    if (context.mounted) await onRefresh();
  }
}

class _DashboardLayout extends OwnerLayout {
  _DashboardLayout(super.context, this.content, this.expired, this.step);
  final _DashboardContent content;
  final bool expired;
  final int step;
  DashboardSnapshot get snapshot => content.snapshot;
  String? get expandedMetric => expired ? null : content.expandedMetric;
  void openVouchers() =>
      Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => const VoucherBatchesPage()));
  Future<void> renew() async {
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x8a001f20),
      builder: (_) => const RenewalPaymentSheet(),
    );
  }

  Widget heroRow() => lane([
    disc(Icons.wifi_rounded, d: 34, fill: foam, tint: deep, r: 11),
    sp(9),
    txt('WashaSpot', 20, white, heavy),
    const Spacer(),
    Container(
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xffe6f2ff),
        border: Border.all(color: white.withAlpha(180)),
      ),
      child: fit(txt(snapshot.owner.initials, 14, deep, bold)),
    ),
  ]);
  Widget metric(
    String label,
    String n,
    IconData icon, {
    required VoidCallback? onTap,
    bool active = false,
    bool sales = false,
    bool expand = false,
  }) {
    return Expanded(
      child: Card(
        margin: EdgeInsets.zero,
        color: active ? c.primary : surface,
        elevation: 0,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: active ? c.primary : border.withAlpha(173)),
        ),
        child: InkWell(
          onTap: expired ? null : onTap,
          child: pad(
            col([
              lane([
                disc(
                  icon,
                  d: 31,
                  tint: active ? c.onPrimary : accent,
                  fill: active ? c.onPrimary.withAlpha(38) : mint,
                  r: 10,
                ),
                const Spacer(),
                if (expand && !expired)
                  ico(
                    active
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    20,
                    active ? c.onPrimary : muted,
                  )
                else if (!expired && onTap != null)
                  ico(Icons.chevron_right_rounded, 19, muted),
              ]),
              gap(9),
              SizedBox(
                height: 18,
                child: fit(txt(label, 14, active ? c.onPrimary : muted)),
              ),
              gap(2),
              SizedBox(
                height: 34,
                child: fit(
                  sales && n != "—"
                      ? lane([
                          txt('TZS', 14, active ? c.onPrimary : ink, bold),
                          sp(5),
                          txt(n, 26, active ? c.onPrimary : ink, heavy),
                        ])
                      : txt(n, 27, active ? c.onPrimary : ink, heavy),
                ),
              ),
            ]),
            16,
            13,
          ),
        ),
      ),
    );
  }

  Widget metrics() => col([
    lane([
      metric(
        l('Connected sessions', 'Miunganisho'),
        snapshot.connectedSessions?.toString() ?? '—',
        Icons.people_alt_outlined,
        active: expandedMetric == 'sessions',
        onTap: () => content.onExpand('sessions'),
        expand: true,
      ),
      sp(11),
      metric(
        l('Routers online', 'Ruta mtandaoni'),
        '${snapshot.routersOnline} / ${snapshot.routersTotal}',
        Icons.router_outlined,
        onTap: _canManageSites(snapshot.owner)
            ? () => context.read<AppController>().requestTab(1)
            : null,
      ),
    ]),
    gap(11),
    lane([
      metric(
        l('Wi-Fi sales', 'Mauzo ya Wi-Fi'),
        snapshot.wifiSalesTzs == null ? '—' : _amount(snapshot.wifiSalesTzs!),
        Icons.bar_chart_rounded,
        active: expandedMetric == 'sales',
        onTap: () => content.onExpand('sales'),
        sales: true,
        expand: true,
      ),
      sp(11),
      metric(
        l('Passes issued', 'Vibali vilivyotolewa'),
        snapshot.passesIssued?.toString() ?? '—',
        Icons.confirmation_number_outlined,
        onTap: openVouchers,
      ),
    ]),
  ]);
  Widget salesPanel({bool expanded = false}) {
    final sites = snapshot.salesBySite ?? const <SiteSales>[];
    final peak = sites.fold<int>(
      0,
      (a, b) => a > b.amountTzs ? a : b.amountTzs,
    );
    return box(
      col([
        lane([
          Expanded(
            child: fit(
              txt(
                expanded
                    ? l('Confirmed sales', 'Mauzo yaliyothibitishwa')
                    : l('Sales by site', 'Mauzo kwa eneo'),
                18,
                ink,
                heavy,
              ),
            ),
          ),
          sp(7),
          txt('TZS', 13, muted, bold),
        ]),
        gap(14),
        if (sites.isEmpty) txt(_salesStatus(strings, snapshot), 14, muted, reg),
        for (final (i, s) in sites.indexed) ...[
          if (i != 0) gap(13),
          lane([
            if (expanded) ...[
              ico(Icons.check_circle_outline_rounded, 18),
              sp(8),
            ],
            Expanded(child: txt(s.name, 14)),
            sp(8),
            txt(_amount(s.amountTzs), 14, ink, bold),
          ]),
          if (!expanded) ...[
            gap(6),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: peak == 0 ? 0 : (s.amountTzs / peak).clamp(0, 1),
                minHeight: 7,
                backgroundColor: v.chartTrack,
                color: accent,
              ),
            ),
          ],
        ],
        if (expanded) ...[
          gap(13),
          line(),
          gap(12),
          lane([
            txt(l('Total', 'Jumla'), 15, ink, bold),
            sp(10),
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child: fit(
                  txt(
                    snapshot.wifiSalesTzs == null
                        ? '—'
                        : _amount(snapshot.wifiSalesTzs!),
                    16,
                    accent,
                    bold,
                  ),
                ),
              ),
            ),
          ]),
        ],
      ]),
      y: 16,
    );
  }

  Widget sessionPanel() => box(
    col([
      txt(l('Connected sessions', 'Miunganisho ya sasa'), 18, ink, bold),
      gap(14),
      lane([
        disc(Icons.people_alt_outlined, d: 51, r: 16),
        sp(14),
        Expanded(
          child: col([
            txt(
              snapshot.connectedSessions == null
                  ? '—'
                  : l(
                      '${snapshot.connectedSessions} online',
                      '${snapshot.connectedSessions} mtandaoni',
                    ),
              22,
              ink,
              heavy,
            ),
            gap(3),
            txt(l('View only', 'Kuangalia tu'), 14, muted),
          ]),
        ),
      ]),
    ]),
  );
  Widget setupPanel() => box(
    col([
      txt(
        l('Get your first site online', 'Anza na eneo lako la kwanza'),
        23,
        ink,
        heavy,
      ),
      gap(10),
      txt(
        l('Step ${step + 1} of 3', 'Hatua ya ${step + 1} kati ya 3'),
        14,
        accent,
        bold,
      ),
      gap(10),
      lane([
        for (int i = 0; i < 3; i++) ...[
          if (i != 0) sp(6),
          Expanded(
            child: Container(
              height: 5,
              decoration: BoxDecoration(
                color: i <= step ? accent : mint,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        ],
      ]),
      gap(14),
      for (final (i, label)
          in (sw
                  ? ['Ongeza eneo', 'Unganisha ruta', 'Chapisha kifurushi']
                  : [
                      'Add a location',
                      'Connect a router',
                      'Publish a Wi-Fi pass',
                    ])
              .indexed) ...[
        gap(13),
        lane([
          disc(
            [
              Icons.add_location_alt_outlined,
              Icons.router_outlined,
              Icons.confirmation_number_outlined,
            ][i],
            d: 44,
            tint: i == step ? accent : muted,
            fill: i == step ? mint : t.scaffoldBackgroundColor,
          ),
          sp(14),
          Expanded(
            child: txt(
              label,
              16,
              i == step ? ink : muted,
              i == step ? bold : FontWeight.w500,
            ),
          ),
        ]),
        gap(13),
        if (i != 2) line(),
      ],
      gap(14),
      primary(
        step == 1
            ? l('Choose location', 'Chagua eneo')
            : step == 2
            ? l('Create Wi-Fi plan', 'Unda kifurushi')
            : l('Add first location', 'Ongeza eneo la kwanza'),
        ic: step == 1 ? Icons.place_outlined : Icons.add_rounded,
        onPressed: () => content.continueSetup(context, step),
      ),
    ]),
    x: 20,
    y: 22,
  );
  Widget filters() => lane([
    Expanded(
      flex: 5,
      child: fit(
        lane([
          ico(Icons.place_outlined, 17),
          sp(5),
          txt(
            snapshot.owner.roles.contains('SALES_AGENT') &&
                    !snapshot.owner.roles.contains('ACCOUNT_OWNER')
                ? strings.text('dashboardAssignedSites')
                : l('All sites', 'Maeneo yote'),
            13,
            ink,
            bold,
          ),
          sp(12),
          Container(height: 15, color: border, width: 1),
          sp(12),
          ico(Icons.calendar_today_outlined, 15),
          sp(6),
          txt(l('Today', 'Leo'), 13, ink, bold),
        ]),
      ),
    ),
    sp(8),
    Expanded(
      flex: 3,
      child: Align(
        alignment: Alignment.centerRight,
        child: fit(
          lane([
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(shape: BoxShape.circle, color: accent),
            ),
            sp(6),
            txt(
              l(
                '${snapshot.updatedMinutesAgo} min ago',
                'Dakika ${snapshot.updatedMinutesAgo} iliyopita',
              ),
              12,
              muted,
            ),
          ]),
        ),
      ),
    ),
  ]);
  Widget locked() => box(
    col([
      lane([
        disc(
          Icons.lock_outline_rounded,
          d: 40,
          tint: v.warning,
          fill: v.warningSurface,
        ),
        sp(12),
        Expanded(
          child: col([
            txt(
              l('Management is locked', 'Usimamizi umefungwa'),
              17,
              ink,
              bold,
            ),
            gap(4),
            txt(
              snapshot.owner.roles.isNotEmpty &&
                      !snapshot.owner.roles.contains('ACCOUNT_OWNER')
                  ? l(
                      'Ask the owner to renew.',
                      'Mwombe mmiliki alipie usajili.',
                    )
                  : l(
                      'Renew to manage your sites.',
                      'Lipa ili usimamie maeneo yako.',
                    ),
              14,
              muted,
              reg,
            ),
          ]),
        ),
      ]),
      if (snapshot.owner.roles.isEmpty ||
          snapshot.owner.roles.contains('ACCOUNT_OWNER')) ...[
        gap(16),
        primary(
          l('Renew subscription', 'Lipia usajili'),
          onPressed: renew,
          arrow: true,
        ),
      ],
    ]),
    x: 16,
    y: 16,
  );
  Widget home(bool first) {
    return ColoredBox(
      color: dark ? const Color(0xff050912) : deep,
      child: SafeArea(
        bottom: false,
        child: ColoredBox(
          color: t.scaffoldBackgroundColor,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Stack(
              children: [
                panorama(h: 199),
                pad(
                  col([
                    gap(22),
                    heroRow(),
                    gap(21),
                    txt(l('Dashboard', 'Muhtasari'), 31, white, heavy),
                    gap(2),
                    fit(txt(snapshot.owner.businessName, 16, foam)),
                    gap(30),
                    if (first) ...[
                      setupPanel(),
                      gap(22),
                      pad(
                        txt(
                          l(
                            'Your totals will appear here after setup.',
                            'Takwimu zitaonekana hapa ukikamilisha hatua hizi.',
                          ),
                          14,
                          muted,
                          reg,
                          TextAlign.center,
                        ),
                      ),
                    ] else ...[
                      if (expired) ...[
                        locked(),
                        gap(16),
                        pad(filters(), 2),
                        gap(12),
                      ] else ...[
                        box(filters(), y: 13, r: 15, x: 13),
                        gap(12),
                      ],
                      metrics(),
                      if (!expired) ...[
                        if (_canManageSites(snapshot.owner)) ...[
                          gap(14),
                          primary(
                            l('Create vouchers', 'Tengeneza vocha'),
                            ic: Icons.confirmation_number_outlined,
                            onPressed: openVouchers,
                          ),
                        ],
                        gap(15),
                        if (expandedMetric == 'sessions')
                          sessionPanel()
                        else
                          salesPanel(expanded: expandedMetric == 'sales'),
                        if (expandedMetric == null &&
                            snapshot.attentionRouter != null) ...[
                          gap(12),
                          _AttentionCard(router: snapshot.attentionRouter!),
                        ],
                      ],
                    ],
                    gap(18),
                  ]),
                  16,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashboardStatePage extends StatelessWidget {
  const _DashboardStatePage({
    required this.title,
    required this.message,
    required this.action,
  });

  final String title;
  final String message;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.headlineMedium),
            const Spacer(),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [action, const SizedBox(height: 15), Text(message)],
              ),
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}

String _salesStatus(AppStrings strings, DashboardSnapshot snapshot) {
  if (snapshot.salesRestricted) return strings.text('dashboardSalesRestricted');
  return strings.text(
    snapshot.salesBySite == null
        ? 'dashboardSalesUnavailable'
        : 'dashboardNoSales',
  );
}

class _AttentionCard extends StatelessWidget {
  const _AttentionCard({required this.router});

  final RouterSummary router;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 11, 12),
        child: Column(
          children: [
            SectionHeading(
              title: strings.text('needsAttention'),
              trailing: Container(
                width: 29,
                height: 22,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: context.ownerColors.warningSurface,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  '1',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: context.ownerColors.warning,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 11),
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => RouterDetailPage(router: router),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: context.ownerColors.warningSurface,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      Icons.warning_amber_rounded,
                      color: context.ownerColors.warning,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          router.name.replaceFirst(
                            'Router',
                            strings.text('router'),
                          ),
                          style: theme.textTheme.labelLarge,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          strings.text('lastSeen', {
                            'count': router.minutesSinceReport,
                          }),
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: theme.colorScheme.secondary,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _amount(int amount) => amount.toString().replaceAllMapped(
  RegExp(r'\B(?=(\d{3})+(?!\d))'),
  (_) => ',',
);
