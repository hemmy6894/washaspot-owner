import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:washaspot_owner/app/app_controller.dart';
import 'package:washaspot_owner/app/washaspot_theme.dart';
import 'package:washaspot_owner/core/data/owner_repositories.dart';
import 'package:washaspot_owner/features/sites/pages/access_point_uptime_page.dart';

class _UptimeFixture extends FixtureOwnerRepository {
  _UptimeFixture({
    this.error,
    this.telemetryError,
    this.empty = false,
    this.pending,
  });

  final String? error;
  final String? telemetryError;
  final bool empty;
  final Completer<Map<String, Object?>>? pending;
  final List<int> requestedDays = [];
  int apReads = 0;

  @override
  Future<List<OwnerAccessPoint>> fetchSiteAccessPoints(String siteId) async {
    apReads++;
    if (error != null) throw OwnerRepositoryException(error!);
    if (empty) return const [];
    return super.fetchSiteAccessPoints(siteId);
  }

  @override
  Future<Map<String, Object?>> fetchSiteUptime({
    required String siteId,
    required DateTime from,
    required DateTime to,
  }) {
    requestedDays.add(to.difference(from).inDays);
    if (error != null) return Future.error(OwnerRepositoryException(error!));
    if (telemetryError != null) {
      return Future.error(OwnerRepositoryException(telemetryError!));
    }
    if (pending != null) return pending!.future;
    return super.fetchSiteUptime(siteId: siteId, from: from, to: to);
  }
}

void main() {
  Future<void> openPage(
    WidgetTester tester, {
    required _UptimeFixture fixture,
    String language = 'en',
    String mode = 'light',
    bool settle = true,
  }) async {
    SharedPreferences.setMockInitialValues({
      'owner_language': language,
      'owner_theme': mode,
    });
    final preferences = await SharedPreferences.getInstance();
    final controller = AppController(preferences)
      ..signIn(
        const OwnerProfile(
          businessName: 'Test owner',
          email: 'owner@example.test',
          initials: 'TO',
        ),
      )
      ..setSubscriptionStatus('ACTIVE');
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppController>.value(value: controller),
          Provider<SiteRepository>.value(value: fixture),
        ],
        child: MaterialApp(
          theme: WashaSpotTheme.light(),
          darkTheme: WashaSpotTheme.dark(),
          themeMode: mode == 'dark' ? ThemeMode.dark : ThemeMode.light,
          home: const AccessPointUptimePage(
            siteName: 'Mikocheni',
            siteId: 'site-001',
          ),
        ),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }

  for (final language in ['en', 'sw']) {
    for (final mode in ['light', 'dark']) {
      testWidgets('18 APs and uptime renders $language $mode', (tester) async {
        final fixture = _UptimeFixture();
        await openPage(
          tester,
          fixture: fixture,
          language: language,
          mode: mode,
        );
        expect(
          find.text(
            language == 'en'
                ? 'APs and uptime'
                : 'Vifaa vya AP na muda wa mtandaoni',
          ),
          findsOneWidget,
        );
        expect(find.text('Lobby access point'), findsOneWidget);
        expect(find.text('Office access point'), findsOneWidget);
        expect(
          find.text('0 measurements returned'),
          language == 'en' ? findsOneWidget : findsNothing,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('18 opens the selected AP and changes the date range', (
    tester,
  ) async {
    final fixture = _UptimeFixture();
    await openPage(tester, fixture: fixture);
    await tester.tap(find.text('Lobby access point'));
    await tester.pumpAndSettle();
    expect(find.text('Lobby access point'), findsWidgets);
    await tester.tap(find.byTooltip('Back').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Change date range'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Last thirty days').last);
    await tester.pumpAndSettle();
    // Opening one saved AP does not request a site-wide uptime measurement.
    expect(fixture.requestedDays, [7, 30]);
    expect(find.text('Mikocheni · Last thirty days'), findsOneWidget);
    await tester.tap(find.text('View event history'));
    await tester.pumpAndSettle();
    expect(find.text('Mikocheni · Last thirty days'), findsOneWidget);
    expect(fixture.requestedDays.last, 30);
  });

  testWidgets('18 distinguishes unavailable telemetry and retries', (
    tester,
  ) async {
    final fixture = _UptimeFixture(error: 'telemetryUnavailable');
    await openPage(tester, fixture: fixture);
    expect(find.text('Network telemetry is unavailable'), findsOneWidget);
    expect(find.text('0 measurements returned'), findsNothing);
    expect(find.text('Lobby access point'), findsNothing);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(fixture.apReads, 2);
  });

  testWidgets(
    '18 keeps saved AP inventory visible when uptime is unavailable',
    (tester) async {
      await openPage(
        tester,
        fixture: _UptimeFixture(telemetryError: 'telemetryUnavailable'),
      );
      expect(find.text('Lobby access point'), findsOneWidget);
      expect(find.text('Office access point'), findsOneWidget);
      expect(find.text('Network telemetry is unavailable'), findsOneWidget);
      expect(find.text('0 measurements returned'), findsNothing);
    },
  );

  testWidgets('18 distinguishes permission denied from unavailable telemetry', (
    tester,
  ) async {
    await openPage(tester, fixture: _UptimeFixture(error: 'permissionDenied'));
    expect(
      find.text('You do not have permission to perform this action.'),
      findsOneWidget,
    );
    expect(find.text('Network telemetry is unavailable'), findsNothing);
  });

  testWidgets('18 has loading and empty inventory states', (tester) async {
    final pending = Completer<Map<String, Object?>>();
    final fixture = _UptimeFixture(pending: pending);
    await openPage(tester, fixture: fixture, settle: false);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    pending.complete({'site_id': 'site-001', 'data': <Object>[]});
    await tester.pumpAndSettle();
    expect(find.text('Lobby access point'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await openPage(tester, fixture: _UptimeFixture(empty: true));
    expect(find.text('No access points reported'), findsOneWidget);
  });
}
