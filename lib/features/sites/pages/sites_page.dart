import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../app/washaspot_theme.dart';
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
                  strings.text('sites'),
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  strings.text('sitesAndEquipment'),
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Chip(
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
                    const SizedBox(width: 8),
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
                        avatar: const Icon(Icons.filter_list_rounded, size: 16),
                        label: Text(strings.text('filterByStatus')),
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Card(
                  child: Column(
                    children: [
                      if (_statusFilter != 'attention')
                        _LocationCard(
                          name: strings.text('mikocheni'),
                          summary: strings.text('mikocheniSiteSummary'),
                          isOnline: true,
                        ),
                      if (_statusFilter == 'all')
                        const Divider(height: 1, indent: 14, endIndent: 14),
                      if (_statusFilter != 'online')
                        _LocationCard(
                          name: strings.text('sinza'),
                          summary: strings.text('sinzaSiteSummary'),
                          isOnline: false,
                        ),
                    ],
                  ),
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
              icon: Icons.add_location_alt_outlined,
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => const AddLocationPage(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationCard extends StatelessWidget {
  const _LocationCard({
    required this.name,
    required this.summary,
    required this.isOnline,
  });

  final String name;
  final String summary;
  final bool isOnline;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      onTap: () => Navigator.of(context).push<void>(
        MaterialPageRoute<void>(builder: (_) => SiteDetailPage(siteName: name)),
      ),
      leading: Icon(
        Icons.place_outlined,
        color: isOnline
            ? context.ownerColors.success
            : context.ownerColors.warning,
      ),
      title: Text(name, style: theme.textTheme.titleSmall),
      subtitle: Text(summary),
      trailing: const Icon(Icons.chevron_right_rounded),
    );
  }
}
