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
                ? 'Ruta 2 · Kifaa 1 cha AP kilichosajiliwa · Vipindi 32'
                : '2 routers · 1 registered AP · 32 sessions',
          ),
          findsOneWidget,
        );
        expect(
          find.text(
            language == 'sw'
                ? 'Ruta 1 kati ya 2 ziko mtandaoni · Vipindi 14'
                : '1 of 2 routers online · 14 sessions',
          ),
          findsOneWidget,
        );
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
    expect(find.text('No locations have been added yet.'), findsOneWidget);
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
    expect(find.text('No locations have been added yet.'), findsOneWidget);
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
