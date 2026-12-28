import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../app/washaspot_theme.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/brand_header.dart';
import '../../../shared/widgets/primary_button.dart';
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

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return SafeArea(
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
              children: [
                const BrandHeader(),
                const SizedBox(height: 20),
                Text(
                  strings.text('locationsTitle'),
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  strings.text('sitesAndEquipment'),
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Chip(
                      backgroundColor:
                          theme.colorScheme.surfaceContainerHighest,
                      side: BorderSide.none,
                      labelStyle: theme.textTheme.labelSmall?.copyWith(
                        color: context.ownerColors.accent,
                        fontWeight: FontWeight.w700,
                      ),
                      label: Text(
                        strings.text(
                          _statusFilter == 'all'
                              ? 'allSites'
                              : _statusFilter == 'online'
                              ? 'online'
                              : 'needsAttention',
                        ),
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                    PopupMenuButton<String>(
                      tooltip: strings.text('filterByStatus'),
                      onSelected: (value) =>
                          setState(() => _statusFilter = value),
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'all',
                          child: Text(strings.text('allSites')),
                        ),
                        PopupMenuItem(
                          value: 'online',
                          child: Text(strings.text('online')),
                        ),
                        PopupMenuItem(
                          value: 'attention',
                          child: Text(strings.text('needsAttention')),
                        ),
                      ],
                      child: Chip(
                        backgroundColor: theme.colorScheme.surface,
                        side: BorderSide(color: theme.colorScheme.outline),
                        labelStyle: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurface,
                          fontWeight: FontWeight.w700,
                        ),
                        avatar: Icon(
                          Icons.filter_list_rounded,
                          size: 16,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        label: Text(strings.text('filterByStatus')),
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                FutureBuilder<List<OwnerSite>>(
                  future: _sitesFuture,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      final error = snapshot.error;
                      return _SitesState(
                        message: strings.text(
                          error is OwnerRepositoryException
                              ? error.messageKey
                              : 'apiRequestFailed',
                        ),
                        action: TextButton(
                          onPressed: () => setState(_loadSites),
                          child: Text(strings.text('retry')),
                        ),
                      );
                    }
                    if (!snapshot.hasData) {
                      return _SitesState(
                        message: strings.text('loading'),
                        action: const CircularProgressIndicator(),
                      );
                    }
                    final sites = snapshot.data!;
                    final visibleSites = sites
                        .where((site) {
                          final hasStaleRouters =
                              site.routerCount != null &&
                              site.onlineRouterCount != null &&
                              site.onlineRouterCount! < site.routerCount!;
                          if (_statusFilter == 'online') {
                            return site.status == 'ACTIVE' && !hasStaleRouters;
                          }
                          if (_statusFilter == 'attention') {
                            return site.status != 'ACTIVE' || hasStaleRouters;
                          }
                          return true;
                        })
                        .toList(growable: false);
                    if (visibleSites.isEmpty) {
                      return _SitesState(
                        message: strings.text(
                          sites.isEmpty
                              ? 'noLocationsYet'
                              : 'noMatchingLocations',
                        ),
                        action: TextButton(
                          onPressed: () => setState(_loadSites),
                          child: Text(strings.text('retry')),
                        ),
                      );
                    }
                    return Card(
                      margin: EdgeInsets.zero,
                      child: Column(
                        children: [
                          for (
                            var index = 0;
                            index < visibleSites.length;
                            index++
                          ) ...[
                            if (index > 0)
                              const Divider(
                                height: 1,
                                indent: 14,
                                endIndent: 14,
                              ),
                            _LocationCard(
                              site: visibleSites[index],
                              summary: _siteSummary(visibleSites[index]),
                              onReturn: () => setState(_loadSites),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 9),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: theme.colorScheme.outline)),
            ),
            child: PrimaryButton(
              label: strings.text('addLocation'),
              onPressed: () async {
                await Navigator.of(context).push<bool>(
                  MaterialPageRoute<bool>(
                    builder: (_) => const AddLocationPage(),
                  ),
                );
                if (mounted) {
                  setState(_loadSites);
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  String _siteSummary(OwnerSite site) {
    final strings = AppStrings.of(context);
    final routerCount = site.routerCount;
    final onlineCount = site.onlineRouterCount;
    final apCount = site.accessPointCount;
    final sessionCount = site.activeSessionCount;
    final routers = routerCount == null
        ? strings.text('siteRouterCountUnavailable')
        : onlineCount != null && onlineCount < routerCount
        ? strings.text('siteRoutersOnlineOf', {
            'online': '$onlineCount',
            'total': '$routerCount',
          })
        : strings.text(
            routerCount == 1 ? 'routerCountSingular' : 'routerCountPlural',
            {'count': '$routerCount'},
          );
    final aps = apCount == 0
        ? null
        : apCount == null
        ? strings.text('siteApCountUnavailable')
        : strings.text(
            apCount == 1
                ? 'siteRegisteredApSingular'
                : 'siteRegisteredApPlural',
            {'count': '$apCount'},
          );
    final sessions = sessionCount == null
        ? strings.text('siteSessionCountUnavailable')
        : strings.text(
            sessionCount == 1
                ? 'siteActiveSessionSingular'
                : 'siteActiveSessionPlural',
            {'count': '$sessionCount'},
          );
    return [routers, ?aps, sessions].join(' · ');
  }
}

class _LocationCard extends StatelessWidget {
  const _LocationCard({
    required this.site,
    required this.summary,
    required this.onReturn,
  });

  final OwnerSite site;
  final String summary;
  final VoidCallback onReturn;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      onTap: () async {
        await Navigator.of(context).push<void>(
          MaterialPageRoute<void>(
            builder: (_) =>
                SiteDetailPage(siteName: site.name, siteId: site.siteId),
          ),
        );
        if (context.mounted) onReturn();
      },
      title: Text(site.name, style: theme.textTheme.titleSmall),
      subtitle: Text(summary),
      trailing: const Icon(Icons.chevron_right_rounded),
    );
  }
}

class _SitesState extends StatelessWidget {
  const _SitesState({required this.message, required this.action});

  final String message;
  final Widget action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(22),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [Text(message), const SizedBox(height: 12), action],
    ),
  );
}
