import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:washaspot_owner/app/app_controller.dart';
import 'package:washaspot_owner/app/washaspot_app.dart';
import 'package:washaspot_owner/core/data/owner_repositories.dart';

class _LocationsFixture extends FixtureOwnerRepository {
  const _LocationsFixture({this.empty = false, this.denied = false});

  final bool empty;
  final bool denied;

  @override
  Future<List<OwnerSite>> fetchSites() async {
    if (denied) {
      throw const OwnerRepositoryException('permissionDenied');
    }
    if (empty) return const [];
    return super.fetchSites();
  }
}

class _PendingLocationsFixture extends FixtureOwnerRepository {
  const _PendingLocationsFixture(this.result);

  final Future<List<OwnerSite>> result;

  @override
  Future<List<OwnerSite>> fetchSites() => result;
}

class _EditableSiteFixture extends FixtureOwnerRepository {
  String? changed;
  int writes = 0;

  @override
  Future<OwnerSite> fetchSite(String siteId) async => OwnerSite(
    siteId: siteId,
    name: changed ?? 'Mikocheni',
    status: 'ACTIVE',
    timeZone: 'Africa/Dar_es_Salaam',
    guestWifiName: 'Guest Wi-Fi',
  );

  @override
  Future<void> updateSite({
    required String siteId,
    required String name,
    required String timeZone,
    required String guestWifiName,
  }) async {
    writes++;
    expect(siteId, 'fixture-site-mikocheni');
    expect(guestWifiName, 'Guest Wi-Fi');
    expect(timeZone, 'Africa/Dar_es_Salaam');
    changed = name;
  }
}

void main() {
  Future<void> openLocations(
    WidgetTester tester, {
    required String language,
    required String theme,
    FixtureOwnerRepository repository = const _LocationsFixture(),
    bool settle = true,
  }) async {
    SharedPreferences.setMockInitialValues({
      'owner_language': language,
      'owner_theme': theme,
    });
    final preferences = await SharedPreferences.getInstance();
    final controller = AppController(preferences)
      ..signIn(
        const OwnerProfile(
          businessName: 'Demo Networks',
          email: 'owner@example.test',
          initials: 'DN',
        ),
      )
      ..setSubscriptionStatus('ACTIVE');
    await tester.pumpWidget(
      createOwnerApp(appController: controller, fixtureRepository: repository),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
    await tester.tap(find.text(language == 'sw' ? 'Maeneo' : 'Sites').last);
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }

  testWidgets('Edit location saves once and refreshes the open site', (
    tester,
  ) async {
    final api = _EditableSiteFixture();
    await openLocations(
      tester,
      language: 'en',
      theme: 'light',
      repository: api,
    );
    await tester.tap(find.text('Mikocheni').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit location'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'New location');
    await tester.tap(find.text('Save location'));
    await tester.pumpAndSettle();
    expect(api.writes, 1);
    expect(find.text('New location'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final language in ['en', 'sw']) {
    for (final theme in ['light', 'dark']) {
      testWidgets('05 Locations counts and navigation $language $theme', (
        tester,
      ) async {
        await openLocations(tester, language: language, theme: theme);
        expect(
          find.text(language == 'sw' ? 'Maeneo' : 'Locations'),
          findsWidgets,
        );
        expect(
          find.text(
            language == 'sw'
                ? 'Ruta 2  ·  Vifaa 1'
                : '2 routers  ·  1 access point',
          ),
          findsOneWidget,
        );
        expect(
          find.text(
            language == 'sw'
                ? 'Ruta 1 kati ya 2 ziko mtandaoni'
                : '1 of 2 routers online',
          ),
          findsOneWidget,
        );
        for (final value in ['32', '14', '46', '4', '1']) {
          expect(find.text(value), findsWidgets);
        }
        await tester.tap(find.text('Mikocheni').last);
        await tester.pumpAndSettle();
        expect(find.text('Mikocheni'), findsWidgets);
        await tester.tap(find.byTooltip('Back').first);
        await tester.pumpAndSettle();
        expect(find.text('Sinza'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('05 Locations shows the empty state', (tester) async {
    await openLocations(
      tester,
      language: 'en',
      theme: 'light',
      repository: const _LocationsFixture(empty: true),
    );
    expect(find.text('Add your first location'), findsOneWidget);
    expect(find.text('Add location'), findsOneWidget);
  });

  testWidgets('05 Locations shows loading until the API returns', (
    tester,
  ) async {
    final pending = Completer<List<OwnerSite>>();
    await openLocations(
      tester,
      language: 'en',
      theme: 'light',
      repository: _PendingLocationsFixture(pending.future),
      settle: false,
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    pending.complete(const []);
    await tester.pumpAndSettle();
    expect(find.text('Add your first location'), findsOneWidget);
  });

  testWidgets('05 Locations shows permission denied with retry', (
    tester,
  ) async {
    await openLocations(
      tester,
      language: 'en',
      theme: 'light',
      repository: const _LocationsFixture(denied: true),
    );
    expect(
      find.text('You do not have permission to perform this action.'),
      findsOneWidget,
    );
    expect(find.text('Try again'), findsOneWidget);
  });
}
