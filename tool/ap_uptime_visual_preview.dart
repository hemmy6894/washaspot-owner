import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:washaspot_owner/app/app_controller.dart';
import 'package:washaspot_owner/app/washaspot_theme.dart';
import 'package:washaspot_owner/core/data/owner_repositories.dart';
import 'package:washaspot_owner/features/sites/pages/access_point_uptime_page.dart';
import 'package:washaspot_owner/features/sites/pages/uptime_event_history_page.dart';

// Synthetic comparison fixture. Production starts at lib/main.dart.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final params = Uri.base.queryParameters;
  final state = params['state'] ?? 'fixture';
  final language = params['language'] ?? 'en';
  final theme = params['theme'] ?? 'light';
  final page = params['page'] ?? 'uptime';
  final preferences = await SharedPreferences.getInstance();
  await preferences.setString('owner_language', language);
  await preferences.setString('owner_theme', theme);
  final controller = AppController(preferences)
    ..signIn(
      const OwnerProfile(
        ownerId: 'fixture-owner-001',
        businessName: 'Demo Networks',
        email: 'owner@example.test',
        initials: 'DN',
      ),
    )
    ..setSubscriptionStatus('ACTIVE');
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AppController>.value(value: controller),
        Provider<SiteRepository>.value(
          value: _UptimeVisualFixture(state, page),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: WashaSpotTheme.light(),
        darkTheme: WashaSpotTheme.dark(),
        themeMode: theme == 'dark' ? ThemeMode.dark : ThemeMode.light,
        initialRoute: page == 'history' ? '/uptime/history' : '/uptime',
        routes: {
          '/': (_) => const Scaffold(body: SizedBox.expand()),
          '/uptime': (_) => const AccessPointUptimePage(
            siteName: 'Mikocheni',
            siteId: 'fixture-site-mikocheni',
          ),
          '/uptime/history': (_) => const UptimeEventHistoryPage(
            siteName: 'Mikocheni',
            siteId: 'fixture-site-mikocheni',
          ),
        },
      ),
    ),
  );
}

class _UptimeVisualFixture extends FixtureOwnerRepository {
  const _UptimeVisualFixture(this.state, this.page);

  final String state;
  final String page;

  @override
  Future<List<OwnerAccessPoint>> fetchSiteAccessPoints(String siteId) {
    if (state == 'unavailable') {
      return Future.error(
        const OwnerRepositoryException('telemetryUnavailable'),
      );
    }
    if (state == 'denied') {
      return Future.error(const OwnerRepositoryException('permissionDenied'));
    }
    if (state == 'empty') return Future.value(const []);
    return super.fetchSiteAccessPoints(siteId);
  }

  @override
  Future<Map<String, Object?>> fetchSiteUptime({
    required String siteId,
    required DateTime from,
    required DateTime to,
  }) {
    if (state == 'unavailable') {
      return Future.error(
        const OwnerRepositoryException('telemetryUnavailable'),
      );
    }
    if (state == 'denied') {
      return Future.error(const OwnerRepositoryException('permissionDenied'));
    }
    if (page == 'history' && state == 'fixture') {
      final today = DateTime.now().toUtc();
      final date = DateTime.utc(today.year, today.month, today.day);
      return Future.value({
        'site_id': siteId,
        'from': from.toUtc().toIso8601String(),
        'to': to.toUtc().toIso8601String(),
        'data': [
          {
            'timestamp': date
                .add(const Duration(hours: 10, minutes: 12))
                .toIso8601String(),
            'status': 'ONLINE',
          },
          {
            'timestamp': date
                .add(const Duration(hours: 9, minutes: 58))
                .toIso8601String(),
            'status': 'OFFLINE',
          },
        ],
      });
    }
    return super.fetchSiteUptime(siteId: siteId, from: from, to: to);
  }
}
