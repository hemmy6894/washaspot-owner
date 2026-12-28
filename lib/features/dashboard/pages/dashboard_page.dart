import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_controller.dart';
import '../../../app/app_strings.dart';
import '../../../app/washaspot_theme.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/brand_header.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/owner_bottom_navigation.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/section_heading.dart';
import '../../routers/pages/router_detail_page.dart';
import '../../subscription/widgets/renewal_payment_sheet.dart';
import '../../settings/pages/owner_settings_page.dart';
import '../../sites/pages/sites_page.dart';
import '../../sites/pages/add_location_page.dart';
import '../../sites/pages/connect_router_page.dart';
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
      setState(() => _selectedIndex = app.requestedTabIndex);
    } else if (app.locationsRefreshVersion !=
        _observedLocationsRefreshVersion) {
      _observedLocationsRefreshVersion = app.locationsRefreshVersion;
      setState(() => _selectedIndex = 1);
    } else if (app.homeRefreshVersion != _observedHomeRefreshVersion) {
      _observedHomeRefreshVersion = app.homeRefreshVersion;
      setState(() => _selectedIndex = 0);
    }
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
      DashboardPage(key: ValueKey(app.homeRefreshVersion)),
      if (hasAccess)
        SitesPage(key: ValueKey(app.locationsRefreshVersion))
      else
        const _SubscriptionLockedTab(),
      if (hasAccess) const WiFiPlansPage() else const _SubscriptionLockedTab(),
      if (hasAccess) const SalesPage() else const _SubscriptionLockedTab(),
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
      bottomNavigationBar: OwnerBottomNavigation(
        selectedIndex: selectedIndex,
        hasAccess: hasAccess,
        onDestinationSelected: (index) {
          if (!hasAccess && index != 0 && index != 4) {
            return;
          }
          setState(() => _selectedIndex = index);
        },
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

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final app = context.read<AppController>();
    _dashboard = context
        .read<DashboardRepository>()
        .fetchDashboard(app.owner!)
        .then((snapshot) {
          app.setSubscriptionStatus(snapshot.subscriptionStatus);
          return snapshot;
        });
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
        return _DashboardContent(
          snapshot: snapshot.data!,
          expandedMetric: _expandedMetric,
          onRenewed: context.read<AppController>().refreshHomeAfterPayment,
          onExpand: (metric) => setState(
            () => _expandedMetric = _expandedMetric == metric ? null : metric,
          ),
        );
      },
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({
    required this.snapshot,
    required this.expandedMetric,
    required this.onExpand,
    required this.onRenewed,
  });

  final DashboardSnapshot snapshot;
  final String? expandedMetric;
  final ValueChanged<String> onExpand;
  final VoidCallback onRenewed;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final app = context.watch<AppController>();
    final isExpired =
        !snapshot.hasActiveSubscription || app.isSubscriptionExpired;
    final isSetupComplete = snapshot.setupComplete ?? app.isSetupComplete;
    final amount = snapshot.wifiSalesTzs == null
        ? strings.text('dataUnavailable')
        : formatTzs(snapshot.wifiSalesTzs!);

    if (!isSetupComplete && !isExpired) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
        children: [
          BrandHeader(
            trailing: CircleAvatar(
              radius: 19,
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
              child: Text(snapshot.owner.initials),
            ),
          ),
          const SizedBox(height: 17),
          Text(
            strings.text('dashboard'),
            style: theme.textTheme.headlineMedium,
          ),
          const SizedBox(height: 2),
          Text(snapshot.owner.businessName, style: theme.textTheme.bodySmall),
          const SizedBox(height: 14),
          const SetupChecklistCard(),
          const SizedBox(height: 12),
          Text(
            strings.text('setupTotalsAppear'),
            style: theme.textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
      children: [
        BrandHeader(
          trailing: CircleAvatar(
            radius: 19,
            backgroundColor: theme.colorScheme.surfaceContainerHighest,
            child: Text(
              snapshot.owner.initials,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          ),
        ),
        const SizedBox(height: 17),
        Text(strings.text('dashboard'), style: theme.textTheme.headlineMedium),
        const SizedBox(height: 2),
        Text(snapshot.owner.businessName, style: theme.textTheme.bodySmall),
        const SizedBox(height: 14),
        if (isExpired) ...[
          NoticeCard(
            title: strings.text('managementLocked'),
            message: strings.text('stillDashboard'),
            color: context.ownerColors.warning,
            surface: context.ownerColors.warningSurface,
            icon: Icons.lock_outline_rounded,
          ),
          const SizedBox(height: 13),
          PrimaryButton(
            label: strings.text('renewSubscription'),
            onPressed: () async {
              final confirmed = await showModalBottomSheet<bool>(
                context: context,
                isScrollControlled: true,
                builder: (_) => const RenewalPaymentSheet(),
              );
              if (confirmed == true) {
                onRenewed();
              }
            },
          ),
          const SizedBox(height: 14),
        ],
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _FilterPill(
              icon: Icons.place_outlined,
              label: strings.text('allSites'),
            ),
            _FilterPill(
              icon: Icons.keyboard_arrow_down_rounded,
              label: strings.text('today'),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.circle, size: 7, color: theme.colorScheme.secondary),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    strings.text('updatedAgo', {
                      'count': snapshot.updatedMinutesAgo,
                    }),
                    style: theme.textTheme.labelSmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 13),
        Row(
          children: [
            Expanded(
              child: _MetricTile(
                icon: Icons.people_alt_outlined,
                label: strings.text('connectedSessions'),
                value: snapshot.connectedSessions?.toString() ?? '—',
                isExpanded: expandedMetric == 'sessions',
                onTap: () => onExpand('sessions'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MetricTile(
                icon: Icons.wifi_rounded,
                label: strings.text('routersOnline'),
                value: '${snapshot.routersOnline} / ${snapshot.routersTotal}',
                onTap: isExpired
                    ? () {}
                    : () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const SitesPage()),
                      ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 11),
        Row(
          children: [
            Expanded(
              child: _MetricTile(
                icon: Icons.bar_chart_rounded,
                label: strings.text('wifiSales'),
                value: amount,
                isExpanded: expandedMetric == 'sales',
                onTap: () => onExpand('sales'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MetricTile(
                icon: Icons.confirmation_number_outlined,
                label: strings.text('passesIssued'),
                value: snapshot.passesIssued?.toString() ?? '—',
                onTap: isExpired
                    ? () {}
                    : () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const VoucherBatchesPage(),
                        ),
                      ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 13),
        if (!isExpired && isSetupComplete)
          PrimaryButton(
            label: strings.text('createVouchers'),
            icon: Icons.confirmation_number_outlined,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const VoucherBatchesPage()),
            ),
          ),
        if (!isExpired && isSetupComplete) const SizedBox(height: 14),
        if (expandedMetric != null) ...[
          _ExpandedMetricCard(snapshot: snapshot, kind: expandedMetric!),
          const SizedBox(height: 12),
        ] else if (!isExpired) ...[
          if (snapshot.salesBySite case final salesBySite?
              when salesBySite.isNotEmpty) ...[
            _SalesBySiteCard(snapshot: snapshot),
            const SizedBox(height: 11),
          ],
          if (snapshot.attentionRouter case final router?)
            _AttentionCard(router: router),
        ],
      ],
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

class SetupChecklistCard extends StatelessWidget {
  const SetupChecklistCard({super.key});

  Future<void> _continueSetup(BuildContext context, AppController app) async {
    final bool? completed;
    if (app.setupStep == 0) {
      completed = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(builder: (_) => const AddLocationPage()),
      );
    } else if (app.setupStep == 1) {
      completed = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => const ConnectRouterPage(siteName: 'Mikocheni'),
        ),
      );
    } else {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(builder: (_) => const VoucherBatchesPage()),
      );
      completed = true;
    }
    if (completed == true) {
      await app.completeSetupStep();
      if (app.setupStep == 1) {
        app.openLocationsAfterSave();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final app = context.watch<AppController>();
    final labels = [
      strings.text('addLocation'),
      strings.text('connectRouter'),
      strings.text('publishPass'),
    ];
    final descriptions = [
      strings.text('setupStepOne'),
      strings.text('setupStepTwo'),
      strings.text('setupStepThree'),
    ];
    final step = app.setupStep;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              strings.text('setupHeading'),
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              strings.text('setupDescription'),
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            for (
              var index = step;
              index == step && index < labels.length;
              index++
            ) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: index == step
                          ? theme.colorScheme.primaryContainer
                          : theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Text(
                      '${index + 1}',
                      style: theme.textTheme.labelMedium,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            labels[index],
                            style: theme.textTheme.labelLarge,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            descriptions[index],
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 14),
            PrimaryButton(
              label: step == 0
                  ? strings.text('addFirstLocation')
                  : strings.text('continue'),
              onPressed: () => _continueSetup(context, app),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 11),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: theme.textTheme.labelMedium),
          const SizedBox(width: 6),
          Icon(icon, size: 16),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    this.isExpanded = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;
  final bool isExpanded;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: '$label, $value',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: onTap,
          child: Card(
            color: isExpanded ? theme.colorScheme.primaryContainer : null,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 10, 11),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(icon, color: theme.colorScheme.secondary, size: 19),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          label,
                          style: theme.textTheme.bodySmall,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Text(
                    value,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SalesBySiteCard extends StatelessWidget {
  const _SalesBySiteCard({required this.snapshot});

  final DashboardSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final salesBySite = snapshot.salesBySite ?? const <SiteSales>[];
    final maxAmount = salesBySite
        .map((site) => site.amountTzs)
        .fold<int>(0, (a, b) => a > b ? a : b);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            SectionHeading(
              title: strings.text('salesBySite'),
              trailing: Text(
                strings.text('todayTzs'),
                style: theme.textTheme.labelSmall,
              ),
            ),
            const SizedBox(height: 12),
            for (var index = 0; index < salesBySite.length; index++) ...[
              _SalesBar(
                site: salesBySite[index],
                maximum: maxAmount,
                color: index == 0
                    ? theme.colorScheme.primary
                    : context.ownerColors.chartSecondary,
              ),
              if (index < salesBySite.length - 1) const SizedBox(height: 9),
            ],
          ],
        ),
      ),
    );
  }
}

class _SalesBar extends StatelessWidget {
  const _SalesBar({
    required this.site,
    required this.maximum,
    required this.color,
  });

  final SiteSales site;
  final int maximum;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                _localizedSiteName(strings, site.name),
                style: theme.textTheme.labelLarge,
              ),
            ),
            Text(formatTzs(site.amountTzs), style: theme.textTheme.labelLarge),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: maximum == 0 ? 0 : site.amountTzs / maximum,
            minHeight: 5,
            backgroundColor: theme.colorScheme.surfaceContainerHighest,
            color: color,
          ),
        ),
      ],
    );
  }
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

class _ExpandedMetricCard extends StatelessWidget {
  const _ExpandedMetricCard({required this.snapshot, required this.kind});

  final DashboardSnapshot snapshot;
  final String kind;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final isSessions = kind == 'sessions';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isSessions
                  ? strings.text('sessionPreview')
                  : strings.text('salesPreview'),
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            if (isSessions) ...[
              Text(
                snapshot.connectedSessions == null
                    ? strings.text('dataUnavailable')
                    : '${snapshot.connectedSessions} · ${strings.text('onlineCustomers', {'count': snapshot.connectedSessions ?? 0})}',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 9),
              Text(
                strings.text('noSessionManagement'),
                style: theme.textTheme.bodySmall,
              ),
            ] else ...[
              for (final site in snapshot.salesBySite ?? const <SiteSales>[])
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: const Icon(Icons.check_circle_outline_rounded),
                  title: Text(_localizedSiteName(strings, site.name)),
                  subtitle: Text(strings.text('receipt')),
                  trailing: Text(
                    formatTzs(site.amountTzs),
                    style: theme.textTheme.labelLarge,
                  ),
                ),
              if (snapshot.salesBySite == null || snapshot.salesBySite!.isEmpty)
                Text(
                  strings.text('dataUnavailable'),
                  style: theme.textTheme.bodySmall,
                ),
            ],
          ],
        ),
      ),
    );
  }
}

String formatTzs(int amount) =>
    'TZS ${amount.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',')}';

String _localizedSiteName(AppStrings strings, String name) {
  return switch (name) {
    'Mikocheni' => strings.text('siteMikocheni'),
    'Sinza' => strings.text('siteSinza'),
    _ => name,
  };
}
