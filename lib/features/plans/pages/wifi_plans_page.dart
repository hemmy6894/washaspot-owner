import '../plan_layout.dart';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_controller.dart';
import '../../../core/data/owner_repositories.dart';
import 'bandwidth_profile_page.dart';
import 'create_wifi_plan_page.dart';
import 'wifi_plan_detail_page.dart';
import 'voucher_batches_page.dart';

class WiFiPlansPage extends StatefulWidget {
  const WiFiPlansPage({super.key, this.siteId});
  final String? siteId;

  @override
  State<WiFiPlansPage> createState() => _WiFiPlansPageState();
}

class _WiFiPlansPageState extends State<WiFiPlansPage> {
  late Future<(List<OwnerWifiPlan>, List<OwnerSite>)> _items;
  String? _selected;
  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _items = _fetch();
  }

  Future<(List<OwnerWifiPlan>, List<OwnerSite>)> _fetch() async {
    final sites = context.read<SiteRepository?>();
    final plans = await context.read<WifiPlanRepository>().fetchPlans();
    try {
      return (plans, await sites?.fetchSites() ?? <OwnerSite>[]);
    } on OwnerRepositoryException {
      // A plan reader may lack access to the location inventory.
      return (plans, <OwnerSite>[]);
    }
  }

  Future<void> _refresh() async {
    setState(_load);
    try {
      await _items;
    } catch (_) {
      /* FutureBuilder displays the error. */
    }
  }

  Future<void> _open(Widget child) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => child));
    if (mounted) setState(_load);
  }

  @override
  Widget build(BuildContext context) {
    final u = PlanLayout(context), app = context.watch<AppController>();
    return FutureBuilder<(List<OwnerWifiPlan>, List<OwnerSite>)>(
      future: _items,
      builder: (context, snap) {
        final (all, sites) = snap.data ?? (<OwnerWifiPlan>[], <OwnerSite>[]);
        final names = <String, String>{
          for (final s in sites) s.siteId: s.name,
          for (final p in all)
            if (p.siteName != null) p.siteId: p.siteName!,
        };
        final site =
            widget.siteId ??
            (names.containsKey(_selected)
                ? _selected
                : all.firstOrNull?.siteId ?? names.keys.firstOrNull);
        final plans = all.where((p) => p.siteId == site).toList();
        final count = plans.where((p) => p.enabled).length;
        void add() => _open(
          CreateWiFiPlanPage(siteId: widget.siteId, initialSiteId: site),
        );
        void choose() => showModalBottomSheet<void>(
          context: context,
          useSafeArea: true,
          builder: (ctx) => SafeArea(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final s in names.entries)
                  ListTile(
                    title: Text(s.value),
                    selected: s.key == site,
                    onTap: () {
                      Navigator.pop(ctx);
                      setState(() => _selected = s.key);
                    },
                  ),
              ],
            ),
          ),
        );
        Widget offer(OwnerWifiPlan p) => u.tap(
          u.pad(
            u.lane([
              u.disc(u.icon(p.durationSeconds), d: 41, r: 14),
              u.sp(12),
              Expanded(
                child: u.col([
                  u.fit(u.txt(p.name, 16, u.ink, bold)),
                  u.gap(4),
                  u.fit(
                    u.txt(
                      u.period(p.durationSeconds, p.name),
                      14,
                      u.muted,
                      reg,
                    ),
                  ),
                ]),
              ),
              u.sp(6),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * .34,
                ),
                child: u.fit(u.txt(u.price(p), 15, u.accent, heavy)),
              ),
              u.sp(6),
              u.ico(Icons.chevron_right_rounded, 18, u.muted),
            ]),
            0,
            14,
          ),
          () => _open(WiFiPlanDetailPage(planId: p.planId)),
        );
        return u.heroPage(
          u.plans,
          app.owner?.businessName ?? '',
          [
            if (snap.connectionState != ConnectionState.done)
              u.waiting()
            else if (snap.hasError)
              u.error(snap.error, retryAction: _refresh)
            else ...[
              if (site != null)
                u.tap(
                  u.box(
                    u.lane([
                      u.disc(Icons.place_outlined, d: 38, r: 13),
                      u.sp(11),
                      Expanded(
                        child: u.fit(
                          u.txt(
                            names[site] ??
                                u.strings.text('locationNotReported'),
                            17,
                            u.ink,
                            bold,
                          ),
                        ),
                      ),
                      if (plans.isNotEmpty) ...[
                        u.badge(u.l('$count active', '$count hai')),
                        u.sp(10),
                      ],
                      if (widget.siteId == null && names.isNotEmpty)
                        u.ico(Icons.keyboard_arrow_down_rounded, 22, u.muted),
                    ]),
                    y: 12,
                    x: 15,
                    r: 18,
                  ),
                  widget.siteId == null && names.isNotEmpty ? choose : null,
                ),
              if (plans.isEmpty) ...[
                u.gap(22),
                u.box(
                  u.col([
                    u.gap(13),
                    Center(child: u.disc(Icons.wifi_rounded, d: 65, r: 24)),
                    u.gap(19),
                    u.txt(
                      u.l('Your first plan', 'Kifurushi cha kwanza'),
                      22,
                      u.ink,
                      heavy,
                      TextAlign.center,
                    ),
                    u.gap(8),
                    u.txt(
                      u.l(
                        'Choose how long guests stay online and what they pay.',
                        'Chagua muda wa intaneti na bei kwa wageni.',
                      ),
                      15,
                      u.muted,
                      reg,
                      TextAlign.center,
                    ),
                    u.gap(22),
                    u.primary(u.add, ic: Icons.add, onPressed: add),
                    u.gap(6),
                  ]),
                ),
              ] else ...[
                for (final active in [true, false])
                  if (plans.any((p) => p.enabled == active)) ...[
                    u.gap(22),
                    u.h(
                      active
                          ? u.l('Available to guests', 'Kwa wageni')
                          : u.l('Inactive plans', 'Vifurushi visivyopatikana'),
                    ),
                    u.gap(10),
                    u.group([
                      for (final p in plans)
                        if (p.enabled == active) offer(p),
                    ]),
                  ],
                u.gap(14),
                u.primary(u.add, ic: Icons.add_rounded, onPressed: add),
                u.gap(21),
                u.group([
                  u.item(
                    Icons.confirmation_number_outlined,
                    u.vouchers,
                    u.l(
                      'Create, print and track',
                      'Unda, chapisha na fuatilia',
                    ),
                    onTap: () => _open(
                      VoucherBatchesPage(
                        siteId: widget.siteId,
                        initialSiteId: site,
                      ),
                    ),
                  ),
                  u.item(
                    Icons.speed_rounded,
                    u.speed,
                    u.l('Download and upload', 'Kupakua na kupakia'),
                    onTap: () => _open(BandwidthProfilePage(siteId: site)),
                  ),
                ]),
              ],
            ],
          ],
          refresh: _refresh,
          action: () {
            Navigator.of(context).popUntil((r) => r.isFirst);
            app.requestTab(4);
          },
        );
      },
    );
  }
}
