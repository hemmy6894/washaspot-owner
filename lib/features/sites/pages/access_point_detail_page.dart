import '../location_layout.dart';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/data/owner_repositories.dart';
import 'uptime_event_history_page.dart';

class AccessPointDetailPage extends StatefulWidget {
  const AccessPointDetailPage({
    super.key,
    required this.siteName,
    this.siteId,
    this.accessPoint,
  });

  final String siteName;
  final String? siteId;
  final OwnerAccessPoint? accessPoint;

  @override
  State<AccessPointDetailPage> createState() => _AccessPointDetailPageState();
}

class _AccessPointDetailPageState extends State<AccessPointDetailPage> {
  late Future<OwnerAccessPoint?> _accessPoint;

  @override
  void initState() {
    super.initState();
    _loadAccessPoint();
  }

  void _loadAccessPoint() {
    final siteId = widget.siteId;
    final apId = widget.accessPoint?.apId;
    _accessPoint = siteId == null || apId == null || apId.startsWith('fixture-')
        ? Future.value(widget.accessPoint)
        : context.read<SiteRepository>().fetchAccessPoint(
            siteId: siteId,
            apId: apId,
          );
  }

  @override
  Widget build(BuildContext context) {
    final u = LocationLayout(context);
    return FutureBuilder<OwnerAccessPoint?>(
      future: _accessPoint,
      builder: (context, snapshot) {
        final ap = snapshot.data;
        return u.page(
          ap?.name ?? widget.accessPoint?.name ?? u.aps,
          [
            if (snapshot.connectionState != ConnectionState.done)
              const Center(child: CircularProgressIndicator())
            else if (ap == null) ...[
              u.txt(u.strings.text('apDetailsLoadFailed')),
              u.error(
                snapshot.error,
                retryAction: () => setState(_loadAccessPoint),
              ),
            ] else ...[
              u.contextRow(widget.siteName),
              u.gap(19),
              u.box(
                u.col([
                  u.lane([
                    u.disc(Icons.wifi_rounded, d: 49),
                    u.sp(13),
                    Expanded(
                      child: u.col([
                        u.txt(u.device(ap.deviceType), 17, u.ink, bold),
                        u.gap(4),
                        u.txt(
                          u.l('Access point', 'Kifaa cha Wi-Fi'),
                          14,
                          u.muted,
                        ),
                      ]),
                    ),
                    if (ap.status == 'ONLINE' || ap.status == 'OFFLINE')
                      u.fit(
                        u.badge(
                          ap.status == 'ONLINE'
                              ? u.online
                              : u.l('Offline', 'Haipo'),
                          type: ap.status == 'ONLINE' ? 0 : 1,
                        ),
                      ),
                  ]),
                  u.gap(17),
                  u.line(),
                  u.detail(
                    u.l('Last seen', 'Mara ya mwisho'),
                    u.lastSeen(ap.lastSeenAt),
                  ),
                  u.line(),
                  u.detail(u.l('Uptime', 'Muda wa huduma'), '—'),
                ]),
                y: 16,
              ),
              u.gap(19),
              u.note(
                Icons.info_outline_rounded,
                u.l(
                  'No monitoring data for this device yet.',
                  'Bado hakuna taarifa za kifaa hiki.',
                ),
              ),
            ],
          ],
          actions: [
            if (ap != null)
              u.primary(
                u.l('Event history', 'Historia ya matukio'),
                ic: Icons.history_rounded,
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => UptimeEventHistoryPage(
                      siteName: widget.siteName,
                      siteId: widget.siteId,
                      backLabelKey: 'backToAccessPoint',
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
