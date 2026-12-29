import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:washaspot_owner/app/app_controller.dart';
import 'package:washaspot_owner/app/washaspot_app.dart';
import 'package:washaspot_owner/core/data/owner_repositories.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> openForm(
    WidgetTester tester,
    FixtureOwnerRepository fixture,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    final app = AppController(preferences)
      ..signIn(
        const OwnerProfile(
          businessName: 'Demo Networks',
          email: 'owner@example.test',
          initials: 'DN',
        ),
      )
      ..previewSetup(true);
    await tester.pumpWidget(
      createOwnerApp(appController: app, fixtureRepository: fixture),
    );
    await tester.pumpAndSettle(const Duration(seconds: 2));
    await tester.tap(find.text('Sites').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Add location'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add location'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Mikocheni');
    await tester.enterText(find.byType(TextField).last, 'Venue Wi-Fi');
  }

  testWidgets('uncertain location save retries the same body and key', (
    tester,
  ) async {
    final fixture = _FlakySitesFixture();
    await openForm(tester, fixture);
    await tester.tap(find.widgetWithText(FilledButton, 'Save location'));
    await tester.pumpAndSettle();
    expect(fixture.keys, hasLength(1));
    expect(find.text('Open Locations'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Save location'));
    await tester.pumpAndSettle();
    expect(fixture.keys, hasLength(2));
    expect(fixture.keys[1], fixture.keys[0]);
    expect(find.text('Locations'), findsOneWidget);
    expect(find.text('Mikocheni'), findsOneWidget);
  });

  testWidgets('changed details after uncertain save cannot create twice', (
    tester,
  ) async {
    final fixture = _FlakySitesFixture();
    await openForm(tester, fixture);
    await tester.tap(find.widgetWithText(FilledButton, 'Save location'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Changed Wi-Fi');
    await tester.tap(find.widgetWithText(FilledButton, 'Save location'));
    await tester.pumpAndSettle();

    expect(fixture.keys, hasLength(1));
    expect(
      find.textContaining('previous save may have created'),
      findsOneWidget,
    );
    tester.testTextInput.hide();
    await tester.ensureVisible(find.text('Open Locations'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open Locations'));
    await tester.pumpAndSettle();
    expect(find.text('Locations'), findsOneWidget);
    expect(fixture.fetches, greaterThanOrEqualTo(2));
  });

  testWidgets('definitive validation failure permits corrected details', (
    tester,
  ) async {
    final fixture = _FlakySitesFixture(
      firstError: const OwnerRepositoryException(
        'validationFailed',
        apiCode: 'VALIDATION_FAILED',
      ),
    );
    await openForm(tester, fixture);
    await tester.tap(find.widgetWithText(FilledButton, 'Save location'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Corrected Wi-Fi');
    tester.testTextInput.hide();
    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'Save location'),
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Save location'));
    await tester.pumpAndSettle();

    expect(fixture.keys, hasLength(2));
    expect(fixture.keys[1], isNot(fixture.keys[0]));
    expect(find.text('Locations'), findsOneWidget);
  });

  testWidgets('save holds the entered details until the API responds', (
    tester,
  ) async {
    final fixture = _PendingSitesFixture();
    await openForm(tester, fixture);
    await tester.tap(find.widgetWithText(FilledButton, 'Save location'));
    await tester.pump();

    expect(fixture.calls, 1);
    expect(
      tester.widget<TextField>(find.byType(TextField).first).enabled,
      false,
    );
    expect(
      tester.widget<TextField>(find.byType(TextField).last).enabled,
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
    expect(find.text('Guest Wi-Fi name'), findsOneWidget);
    fixture.pending.complete(
      const OwnerSite(
        siteId: 'site-created-once',
        name: 'Mikocheni',
        guestWifiName: 'Venue Wi-Fi',
        status: 'ACTIVE',
        timeZone: 'Africa/Dar_es_Salaam',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Locations'), findsOneWidget);
  });
}

class _FlakySitesFixture extends FixtureOwnerRepository {
  _FlakySitesFixture({
    this.firstError = const OwnerRepositoryException('networkUnavailable'),
  });

  final OwnerRepositoryException firstError;
  final List<String> keys = [];
  final List<OwnerSite> saved = [];
  int fetches = 0;

  @override
  Future<List<OwnerSite>> fetchSites() async {
    fetches++;
    return List<OwnerSite>.of(saved);
  }

  @override
  Future<OwnerSite> createSite({
    required String name,
    required String timeZone,
    String? guestWifiName,
    String? address,
    required String idempotencyKey,
  }) async {
    keys.add(idempotencyKey);
    if (keys.length == 1) {
      throw firstError;
    }
    final site = OwnerSite(
      siteId: 'site-created-once',
      name: name,
      guestWifiName: guestWifiName,
      status: 'ACTIVE',
      timeZone: timeZone,
    );
    saved.add(site);
    return site;
  }
}

class _PendingSitesFixture extends FixtureOwnerRepository {
  final pending = Completer<OwnerSite>();
  int calls = 0;

  @override
  Future<OwnerSite> createSite({
    required String name,
    required String timeZone,
    String? guestWifiName,
    String? address,
    required String idempotencyKey,
  }) {
    calls++;
    return pending.future;
  }
}
