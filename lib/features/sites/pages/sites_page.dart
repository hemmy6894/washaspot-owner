import '../../../app/app_controller.dart';
import '../location_layout.dart';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../core/data/owner_repositories.dart';
import 'add_location_page.dart';
import 'site_detail_page.dart';

class SitesPage extends StatefulWidget {
  const SitesPage({super.key});

  @override
  State<SitesPage> createState() => _SitesPageState();
}

class _SitesPageState extends State<SitesPage> {
  String _statusFilter = 'all';
  late Future<List<OwnerSite>> _sitesFuture;

  @override
  void initState() {
    super.initState();
    _loadSites();
  }

  void _loadSites() {
    _sitesFuture = context.read<SiteRepository>().fetchSites();
  }

  Future<void> _refresh() async {
    setState(_loadSites);
    try {
      await _sitesFuture;
    } catch (_) {
      /* Reported by FutureBuilder. */
    }
  }

  Future<void> _open(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    if (mounted) setState(_loadSites);
  }

  @override
  Widget build(BuildContext context) {
    final u = LocationLayout(context), t = AppStrings.of(context).text;
    final app = context.watch<AppController>();
    final add = u.primary(
      u.l('Add location', 'Ongeza eneo'),
      ic: Icons.add_rounded,
      onPressed: () => _open(const AddLocationPage()),
    );
    return FutureBuilder<List<OwnerSite>>(
      future: _sitesFuture,
      builder: (context, snapshot) {
        final all = snapshot.data ?? const <OwnerSite>[];
        final visible = all.where((site) {
          final healthy =
              site.status == 'ACTIVE' &&
              site.onlineRouterCount != null &&
              site.onlineRouterCount == site.routerCount;
          return _statusFilter == 'all' ||
              (_statusFilter == 'online' ? healthy : !healthy);
        }).toList();
        String total(int? Function(OwnerSite) read) =>
            visible.any((e) => read(e) == null)
            ? '—'
            : visible.fold<int>(0, (sum, e) => sum + read(e)!).toString();
        return u.heroPage(
          u.sites,
          app.owner?.businessName ?? 'WashaSpot',
          [
            if (snapshot.connectionState != ConnectionState.done)
              const Center(child: CircularProgressIndicator())
            else if (snapshot.hasError)
              u.error(snapshot.error, retryAction: _refresh)
            else if (all.isEmpty)
              u.box(
                u.col([
                  u.gap(20),
                  Center(
                    child: u.disc(
                      Icons.add_location_alt_outlined,
                      d: 65,
                      r: 22,
                    ),
                  ),
                  u.gap(22),
                  u.txt(
                    u.l('Add your first location', 'Ongeza eneo la kwanza'),
                    21,
                    u.ink,
                    heavy,
                    TextAlign.center,
                  ),
                  u.gap(12),
                  u.txt(
                    u.l(
                      'Give your Wi-Fi a home.',
                      'Chagua mahali pa Wi-Fi yako.',
                    ),
                    15,
                    u.muted,
                    reg,
                    TextAlign.center,
                  ),
                  u.gap(25),
                  add,
                  u.gap(5),
                ]),
              )
            else ...[
              u.scores(
                total((s) => s.routerCount),
                total((s) => s.accessPointCount),
                total((s) => s.activeSessionCount),
              ),
              u.gap(24),
              PopupMenuButton<String>(
                tooltip: t('filterByStatus'),
                onSelected: (value) => setState(() => _statusFilter = value),
                itemBuilder: (_) => [
                  for (final entry in {
                    'all': 'allSites',
                    'online': 'online',
                    'attention': 'needsAttention',
                  }.entries)
                    PopupMenuItem(
                      value: entry.key,
                      child: Text(t(entry.value)),
                    ),
                ],
                child: u.h(
                  _statusFilter == 'all'
                      ? u.l('Your locations', 'Maeneo yako')
                      : t(
                          _statusFilter == 'online'
                              ? 'online'
                              : 'needsAttention',
                        ),
                  '${visible.length}',
                ),
              ),
              u.gap(12),
              if (visible.isEmpty)
                u.secondary(
                  t('noMatchingLocations'),
                  onPressed: () => setState(() => _statusFilter = 'all'),
                ),
              for (final site in visible) ...[
                u.tap(
                  u.box(
                    u.lane([
                      u.disc(Icons.storefront_outlined, d: 45),
                      u.sp(13),
                      Expanded(
                        child: u.col([
                          u.lane([
                            Expanded(
                              child: u.fit(u.txt(site.name, 17, u.ink, bold)),
                            ),
                            u.sp(6),
                            u.ico(Icons.people_alt_outlined, 16, u.muted),
                            u.sp(5),
                            u.txt(
                              '${site.activeSessionCount ?? "—"}',
                              14,
                              u.muted,
                              bold,
                            ),
                          ]),
                          u.gap(6),
                          u.fit(u.txt(_summary(site, u), 14, u.muted, reg)),
                        ]),
                      ),
                      u.sp(11),
                      u.ico(Icons.chevron_right_rounded, 21, u.muted),
                    ]),
                    x: 14,
                    y: 17,
                    r: 18,
                  ),
                  () => _open(
                    SiteDetailPage(siteName: site.name, siteId: site.siteId),
                  ),
                ),
                u.gap(11),
              ],
              u.gap(9),
              add,
            ],
          ],
          label: t('more'),
          action: () => app.requestTab(4),
          refresh: _refresh,
        );
      },
    );
  }

  String _summary(OwnerSite site, LocationLayout u) {
    final r = site.routerCount,
        a = site.accessPointCount,
        n = site.onlineRouterCount;
    final routers = r != null && n != null && n < r
        ? u.strings.text('siteRoutersOnlineOf', {'online': '$n', 'total': '$r'})
        : u.l(
            '${r ?? "—"} ${r == 1 ? "router" : "routers"}',
            'Ruta ${r ?? "—"}',
          );
    return [
      routers,
      if (a != 0)
        u.l(
          '${a ?? "—"} access ${a == 1 ? "point" : "points"}',
          'Vifaa ${a ?? "—"}',
        ),
    ].join('  ·  ');
  }
}
