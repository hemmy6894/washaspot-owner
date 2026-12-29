import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:washaspot_owner/app/app_controller.dart';
import 'package:washaspot_owner/app/app_strings.dart';
import 'package:washaspot_owner/app/washaspot_app.dart';
import 'package:washaspot_owner/app/washaspot_theme.dart';
import 'package:washaspot_owner/core/data/owner_repositories.dart';
import 'package:washaspot_owner/features/sites/pages/access_point_detail_page.dart';
import 'package:washaspot_owner/features/sites/pages/access_point_setup_page.dart';

class _ApFixture extends FixtureOwnerRepository {
  _ApFixture({this.failFirst = false});

  final bool failFirst;
  final List<String> keys = [];
  final List<String> names = [];

  @override
  Future<OwnerAccessPoint> registerAccessPoint({
    required String siteId,
    required String name,
    required String deviceType,
    required String idempotencyKey,
  }) async {
    keys.add(idempotencyKey);
    names.add(name);
    if (failFirst && keys.length == 1) {
      throw const OwnerRepositoryException('networkUnavailable');
    }
    return OwnerAccessPoint(
      apId: 'fixture-new-ap',
      name: name,
      deviceType: deviceType,
      compatibility: 'UNKNOWN',
      status: 'UNKNOWN',
    );
  }
}

class _FreshDetailFixture extends FixtureOwnerRepository {
  _FreshDetailFixture({this.denied = false});

  bool denied;
  int reads = 0;

  @override
  Future<OwnerAccessPoint> fetchAccessPoint({
    required String siteId,
    required String apId,
  }) async {
    reads++;
    if (denied) throw const OwnerRepositoryException('permissionDenied');
    return const OwnerAccessPoint(
      apId: 'ap-real',
      name: 'Lobby access point',
      compatibility: 'UNKNOWN',
      status: 'UNKNOWN',
    );
  }
}

class _PendingApFixture extends FixtureOwnerRepository {
  final pending = Completer<OwnerAccessPoint>();
  int calls = 0;

  @override
  Future<OwnerAccessPoint> registerAccessPoint({
    required String siteId,
    required String name,
    required String deviceType,
    required String idempotencyKey,
  }) {
    calls++;
    return pending.future;
  }
}

void main() {
  Future<void> openDirect(
    WidgetTester tester, {
    required Widget page,
    required FixtureOwnerRepository fixture,
    required String language,
    required String mode,
  }) async {
    SharedPreferences.setMockInitialValues({
      'owner_language': language,
      'owner_theme': mode,
    });
    final app = AppController(await SharedPreferences.getInstance())
      ..signIn(
        const OwnerProfile(
          businessName: 'Demo Networks',
          email: 'owner@example.test',
          initials: 'DN',
        ),
      )
      ..setSubscriptionStatus('ACTIVE');
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppController>.value(value: app),
          Provider<SiteRepository>.value(value: fixture),
        ],
        child: MaterialApp(
          theme: WashaSpotTheme.light(),
          darkTheme: WashaSpotTheme.dark(),
          themeMode: mode == 'dark' ? ThemeMode.dark : ThemeMode.light,
          home: page,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openSetup(
    WidgetTester tester,
    FixtureOwnerRepository fixture,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final app = AppController(await SharedPreferences.getInstance())
      ..signIn(
        const OwnerProfile(
          businessName: 'Demo Networks',
          email: 'owner@example.test',
          initials: 'DN',
        ),
      )
      ..setSubscriptionStatus('ACTIVE');
    await tester.pumpWidget(
      createOwnerApp(appController: app, fixtureRepository: fixture),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sites').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mikocheni').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Add device'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add device'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Access point').last);
    await tester.pumpAndSettle();

    expect(find.text('Add access point'), findsOneWidget);
  }

  Future<void> fillSetup(WidgetTester tester, {String name = 'Test AP'}) async {
    await tester.enterText(find.byType(TextField).first, name);
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('MikroTik RouterOS access point').last);
    await tester.pumpAndSettle();
  }

  testWidgets('07B Cancel returns to the device chooser', (tester) async {
    await openSetup(tester, _ApFixture());
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Add device'), findsOneWidget);
    expect(find.text('MikroTik router'), findsOneWidget);
  });

  testWidgets('07B uncertain save blocks changed AP details', (tester) async {
    final fixture = _ApFixture(failFirst: true);
    await openSetup(tester, fixture);
    await fillSetup(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Save access point'));
    await tester.pumpAndSettle();
    expect(fixture.keys, hasLength(1));

    await tester.enterText(find.byType(TextField).first, 'Different AP');
    await tester.tap(find.widgetWithText(FilledButton, 'Save access point'));
    await tester.pumpAndSettle();
    expect(fixture.keys, hasLength(1));
    tester.testTextInput.hide();
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('The previous save may have registered'),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Back to Mikocheni'));
    await tester.pumpAndSettle();
    expect(find.text('Mikocheni'), findsWidgets);
    expect(find.text('Add device'), findsOneWidget);
  });

  testWidgets('07B retry reuses key; 07D and 07C return to site', (
    tester,
  ) async {
    final fixture = _ApFixture(failFirst: true);
    await openSetup(tester, fixture);
    await fillSetup(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Save access point'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Save access point'));
    await tester.pumpAndSettle();
    expect(fixture.keys, hasLength(2));
    expect(fixture.keys.last, fixture.keys.first);
    expect(fixture.names, ['Test AP', 'Test AP']);
    expect(find.text('Access point saved'), findsOneWidget);
    expect(find.text('Monitoring unavailable'), findsOneWidget);

    await tester.tap(find.text('Monitoring unavailable'));
    await tester.pumpAndSettle();
    expect(find.text('Not reported'), findsWidgets);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Back to Mikocheni'));
    await tester.pumpAndSettle();
    expect(find.text('Mikocheni'), findsWidgets);
    expect(find.text('Add device'), findsOneWidget);
    expect(find.text('Access point saved'), findsNothing);
  });

  testWidgets('07B holds fields and Back during a pending save', (
    tester,
  ) async {
    final fixture = _PendingApFixture();
    await openSetup(tester, fixture);
    await fillSetup(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Save access point'));
    await tester.pump();
    expect(fixture.calls, 1);
    expect(
      tester.widget<TextField>(find.byType(TextField).first).enabled,
      false,
    );
    expect(
      tester
          .widget<DropdownButtonFormField<String>>(
            find.byType(DropdownButtonFormField<String>),
          )
          .onChanged,
      isNull,
    );
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text('Add access point'), findsOneWidget);
    fixture.pending.complete(
      const OwnerAccessPoint(
        apId: 'fixture-pending-ap',
        name: 'Test AP',
        compatibility: 'UNKNOWN',
        status: 'UNKNOWN',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Access point saved'), findsOneWidget);
  });

  testWidgets('07C fresh API status replaces stale list status', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final app = AppController(await SharedPreferences.getInstance())
      ..signIn(
        const OwnerProfile(
          businessName: 'Demo Networks',
          email: 'owner@example.test',
          initials: 'DN',
        ),
      )
      ..setSubscriptionStatus('ACTIVE');
    final fixture = _FreshDetailFixture();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppController>.value(value: app),
          Provider<SiteRepository>.value(value: fixture),
        ],
        child: MaterialApp(
          theme: WashaSpotTheme.light(),
          home: const AccessPointDetailPage(
            siteName: 'Mikocheni',
            siteId: 'site-real',
            accessPoint: OwnerAccessPoint(
              apId: 'ap-real',
              name: 'Lobby access point',
              compatibility: 'SUPPORTED',
              status: 'ONLINE',
              lastSeenAt: null,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(fixture.reads, 1);
    expect(find.text('Not reported'), findsOneWidget);
    expect(find.text('Reporting normally'), findsNothing);
    expect(find.textContaining('99.2%'), findsNothing);
  });

  testWidgets('07C denied detail can retry without showing health', (
    tester,
  ) async {
    final fixture = _FreshDetailFixture(denied: true);
    await openDirect(
      tester,
      page: const AccessPointDetailPage(
        siteName: 'Mikocheni',
        siteId: 'site-real',
        accessPoint: OwnerAccessPoint(
          apId: 'ap-real',
          name: 'Lobby access point',
          compatibility: 'SUPPORTED',
          status: 'ONLINE',
        ),
      ),
      fixture: fixture,
      language: 'en',
      mode: 'light',
    );
    expect(
      find.text('Access point details could not be loaded.'),
      findsOneWidget,
    );
    expect(
      find.text('You do not have permission to perform this action.'),
      findsOneWidget,
    );
    expect(find.text('Reporting normally'), findsNothing);
    fixture.denied = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(fixture.reads, 2);
    expect(find.text('Not reported'), findsOneWidget);
  });

  for (final language in ['en', 'sw']) {
    for (final mode in ['light', 'dark']) {
      testWidgets('07B and 07D render $language $mode', (tester) async {
        final strings = AppStrings(Locale(language));
        await openDirect(
          tester,
          page: const AccessPointSetupPage(
            siteName: 'Mikocheni',
            siteId: 'site-001',
          ),
          fixture: _ApFixture(),
          language: language,
          mode: mode,
        );
        expect(
          find.text(
            language == 'en' ? 'Add access point' : 'Ongeza kifaa cha Wi-Fi',
          ),
          findsOneWidget,
        );
        expect(
          find.text(language == 'en' ? 'Device name' : 'Jina la kifaa'),
          findsOneWidget,
        );
        expect(
          find.text(language == 'en' ? 'Device type' : 'Aina ya kifaa'),
          findsOneWidget,
        );
        expect(
          find.text(language == 'en' ? 'Save access point' : 'Hifadhi kifaa'),
          findsOneWidget,
        );
        await tester.enterText(find.byType(TextField).first, 'Test AP');
        await tester.tap(find.byType(DropdownButtonFormField<String>));
        await tester.pumpAndSettle();
        await tester.tap(find.text(strings.text('mikrotikApDevice')).last);
        await tester.pumpAndSettle();
        await tester.tap(
          find.widgetWithText(
            FilledButton,
            language == 'en' ? 'Save access point' : 'Hifadhi kifaa',
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(
            language == 'en' ? 'Access point saved' : 'Kifaa kimehifadhiwa',
          ),
          findsOneWidget,
        );
        expect(
          find.text(
            language == 'en'
                ? 'Monitoring unavailable'
                : 'Ufuatiliaji haupatikani',
          ),
          findsOneWidget,
        );
        expect(
          find.text(language == 'en' ? 'Back to Mikocheni' : 'Rudi Mikocheni'),
          findsOneWidget,
        );
      });

      testWidgets('07C unknown status renders $language $mode', (tester) async {
        await openDirect(
          tester,
          page: const AccessPointDetailPage(
            siteName: 'Mikocheni',
            siteId: 'site-real',
            accessPoint: OwnerAccessPoint(
              apId: 'ap-real',
              name: 'Lobby access point',
              compatibility: 'UNKNOWN',
              status: 'UNKNOWN',
            ),
          ),
          fixture: _FreshDetailFixture(),
          language: language,
          mode: mode,
        );
        expect(
          find.text(language == 'en' ? 'Not reported' : 'Hakuna taarifa'),
          findsOneWidget,
        );
        expect(
          find.text(language == 'en' ? 'Uptime' : 'Muda wa huduma'),
          findsOneWidget,
        );
        expect(
          find.text(language == 'en' ? 'Event history' : 'Historia ya matukio'),
          findsOneWidget,
        );
        expect(find.byType(BackButton), findsOneWidget);
        expect(find.textContaining('99.2%'), findsNothing);
      });
    }
  }
}
