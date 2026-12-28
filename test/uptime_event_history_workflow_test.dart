import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:washaspot_owner/app/app_controller.dart';
import 'package:washaspot_owner/app/washaspot_theme.dart';
import 'package:washaspot_owner/core/data/owner_repositories.dart';
import 'package:washaspot_owner/features/sites/pages/access_point_uptime_page.dart';
import 'package:washaspot_owner/features/sites/pages/access_point_detail_page.dart';
import 'package:washaspot_owner/features/sites/pages/uptime_event_history_page.dart';

class _HistoryFixture extends FixtureOwnerRepository {
  _HistoryFixture({
    this.error,
    this.empty = false,
    this.malformed = false,
    this.pending,
  });

  final String? error;
  final bool empty;
  final bool malformed;
  final Completer<Map<String, Object?>>? pending;
  final requestedDays = <int>[];
  int reads = 0;

  @override
  Future<Map<String, Object?>> fetchSiteUptime({
    required String siteId,
    required DateTime from,
    required DateTime to,
  }) {
    reads++;
    requestedDays.add(to.difference(from).inDays);
    if (error != null) return Future.error(OwnerRepositoryException(error!));
    if (pending != null) return pending!.future;
    return Future.value({
      'site_id': siteId,
      'from': from.toUtc().toIso8601String(),
      'to': to.toUtc().toIso8601String(),
      'data': malformed
          ? <Object>[
              {'status': 'ONLINE'},
            ]
          : empty
          ? <Object>[]
          : <Object>[
              {'timestamp': '2026-12-27T09:58:00Z', 'status': 'OFFLINE'},
              {'timestamp': '2026-12-27T10:12:00Z', 'status': 'ONLINE'},
            ],
    });
  }
}

void main() {
  Future<void> openHistory(
    WidgetTester tester, {
    required _HistoryFixture fixture,
    String language = 'en',
    String mode = 'light',
    bool settle = true,
  }) async {
    SharedPreferences.setMockInitialValues({
      'owner_language': language,
      'owner_theme': mode,
    });
    final controller = AppController(await SharedPreferences.getInstance())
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
          home: const UptimeEventHistoryPage(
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
      testWidgets('18A renders API measurements in $language $mode', (
        tester,
      ) async {
        await openHistory(
          tester,
          fixture: _HistoryFixture(),
          language: language,
          mode: mode,
        );
        expect(
          find.text(
            language == 'en' ? 'Uptime events' : 'Matukio ya muda wa mtandaoni',
          ),
          findsOneWidget,
        );
        expect(
          find.text(language == 'en' ? 'All devices' : 'Vifaa vyote'),
          findsOneWidget,
        );
        expect(
          find.text(
            language == 'en' ? 'Online measurement' : 'Kipimo cha mtandaoni',
          ),
          findsOneWidget,
        );
        expect(
          find.text(
            language == 'en'
                ? 'Offline measurement'
                : 'Kipimo cha nje ya mtandao',
          ),
          findsOneWidget,
        );
        expect(find.text('Device reporting restored'), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('18A changes range and opens only returned measurement details', (
    tester,
  ) async {
    final fixture = _HistoryFixture();
    await openHistory(tester, fixture: fixture);
    await tester.tap(find.text('Online measurement'));
    await tester.pumpAndSettle();
    expect(find.text('Measurement details'), findsOneWidget);
    expect(find.text('2026-12-27 10:12 UTC'), findsWidgets);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Change date range'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Last thirty days').last);
    await tester.pumpAndSettle();
    expect(find.text('Mikocheni · Last thirty days'), findsOneWidget);
    expect(fixture.requestedDays, [7, 30]);
  });

  testWidgets('18A keeps empty, unavailable, and denied states distinct', (
    tester,
  ) async {
    await openHistory(tester, fixture: _HistoryFixture(empty: true));
    expect(find.text('No measurements in this range'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    final unavailable = _HistoryFixture(error: 'telemetryUnavailable');
    await openHistory(tester, fixture: unavailable);
    expect(find.text('Network telemetry is unavailable'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(unavailable.reads, 2);
    await tester.pumpWidget(const SizedBox());
    await openHistory(
      tester,
      fixture: _HistoryFixture(error: 'permissionDenied'),
    );
    expect(
      find.text('You do not have permission to perform this action.'),
      findsOneWidget,
    );
    expect(find.text('Network telemetry is unavailable'), findsNothing);
  });

  testWidgets('18A rejects malformed measurement data', (tester) async {
    await openHistory(tester, fixture: _HistoryFixture(malformed: true));
    expect(
      find.text('Uptime history could not be loaded. Try again.'),
      findsOneWidget,
    );
    expect(find.text('No measurements in this range'), findsNothing);
  });

  testWidgets('18A dark Back and Retry use the shared accent role', (
    tester,
  ) async {
    final accent = WashaSpotTheme.dark()
        .extension<OwnerSemanticColors>()!
        .accent;
    await openHistory(
      tester,
      fixture: _HistoryFixture(error: 'telemetryUnavailable'),
      mode: 'dark',
    );
    final back = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Back to uptime'),
    );
    final retry = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Try again'),
    );
    expect(back.style?.foregroundColor?.resolve({}), accent);
    expect(retry.style?.foregroundColor?.resolve({}), accent);
  });

  testWidgets('18A Kiswahili range sheet fits a small phone', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await openHistory(
      tester,
      fixture: _HistoryFixture(error: 'telemetryUnavailable'),
      language: 'sw',
      mode: 'dark',
    );
    await tester.tap(find.text('Badili kipindi cha tarehe'));
    await tester.pumpAndSettle();
    expect(find.text('Siku thelathini zilizopita'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('18A shows loading then Back returns to 18', (tester) async {
    final pending = Completer<Map<String, Object?>>();
    await openHistory(
      tester,
      fixture: _HistoryFixture(pending: pending),
      settle: false,
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    pending.complete({'site_id': 'site-001', 'data': <Object>[]});
    await tester.pumpAndSettle();
    expect(find.text('No measurements in this range'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());

    SharedPreferences.setMockInitialValues({
      'owner_language': 'en',
      'owner_theme': 'light',
    });
    final controller = AppController(await SharedPreferences.getInstance())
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
          Provider<SiteRepository>.value(value: _HistoryFixture()),
        ],
        child: MaterialApp(
          theme: WashaSpotTheme.light(),
          home: const AccessPointUptimePage(
            siteName: 'Mikocheni',
            siteId: 'site-001',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('View event history'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Back to uptime'));
    await tester.pumpAndSettle();
    expect(find.text('APs and uptime'), findsOneWidget);
  });

  testWidgets('18A returns to AP detail when opened there', (tester) async {
    SharedPreferences.setMockInitialValues({
      'owner_language': 'en',
      'owner_theme': 'light',
    });
    final controller = AppController(await SharedPreferences.getInstance())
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
          Provider<SiteRepository>.value(value: _HistoryFixture()),
        ],
        child: MaterialApp(
          theme: WashaSpotTheme.light(),
          home: const AccessPointDetailPage(
            siteName: 'Mikocheni',
            siteId: 'site-001',
            accessPoint: OwnerAccessPoint(
              apId: 'ap-001',
              name: 'Lobby access point',
              compatibility: 'SUPPORTED',
              status: 'ONLINE',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('View event history'));
    await tester.pumpAndSettle();
    expect(find.text('Back to access point'), findsOneWidget);
    await tester.tap(find.text('Back to access point'));
    await tester.pumpAndSettle();
    expect(find.text('Lobby access point'), findsOneWidget);
  });
}
