import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:washaspot_owner/app/app_controller.dart';
import 'package:washaspot_owner/app/washaspot_theme.dart';
import 'package:washaspot_owner/core/data/owner_repositories.dart';
import 'package:washaspot_owner/features/routers/widgets/guest_setup_sheet.dart';
import 'package:washaspot_owner/features/routers/widgets/router_onboarding_sheet.dart';

const _router =
    ':do { /tool fetch url="https://owner.test/api/v1/router-onboarding/script" '
    'http-header-field="X-WashaSpot-Token:router-test" check-certificate=yes '
    'dst-path=washaspot-bootstrap.rsc; /import file-name=washaspot-bootstrap.rsc; } '
    'on-error={ :error "Router setup failed" }';
const _guest =
    '{ :local wsFailure "Guest download failed"; '
    ':do { /tool fetch url="https://guest.test:8443/api/v1/router-onboarding/guest-script" '
    'http-header-field="X-WashaSpot-Token:guest-test" check-certificate=yes '
    'dst-path=ws-guest.rsc; /import file-name=ws-guest.rsc; } '
    'on-error={ :error \$wsFailure }; }';
void expectSecureSetup(String actual, String original) {
  expect(actual, endsWith(' $original }'));
  expect(actual, contains('builtin-trust-anchors=trusted'));
  expect(actual, contains('get builtin-trust-store'));
  expect(actual, contains('get current-defaults'));
  expect(actual, contains(r'($wsStore,"fetch")'));
  expect(actual, isNot(contains('builtin-trust-store=all')));
  expect(actual, isNot(contains('check-certificate=no')));
  expect(actual, isNot(contains('\n')));
}

class _Setup extends FixtureOwnerRepository implements GuestSetupRepository {
  int starts = 0;
  bool claimed = false;
  String? selectedMode, selectedName;
  bool legacy = false;
  bool restartRequested = false;

  @override
  Future<RouterOnboarding> fetchRouterOnboarding(String routerId) async =>
      RouterOnboarding(
        routerId: routerId,
        status: claimed
            ? 'CLAIMED'
            : starts == 0
            ? 'NOT_STARTED'
            : 'PENDING',
        connectionConfigured: false,
        guestSetupAvailable: true,
        restartSetupAvailable: !legacy,
        wifiModes: legacy ? const [] : const ['EXTERNAL', 'BUILT_IN', 'BOTH'],
        wifiSsid: 'NJ PUBLIC INTERNET',
      );

  @override
  Future<RouterOnboarding> prepareGuestSetup(
    String routerId, {
    required bool pairing,
    bool allowRestart = false,
    String wifiMode = 'EXTERNAL',
    String? wifiSsid,
  }) async {
    restartRequested = allowRestart;
    selectedMode = wifiMode;
    selectedName = wifiSsid;
    starts++;
    return RouterOnboarding(
      routerId: routerId,
      status: 'PENDING',
      connectionConfigured: !pairing,
      guestSetupAvailable: true,
      allowRestart: allowRestart,
      wifiMode: wifiMode,
      wifiSsid: wifiSsid,
      testCode: 'test-only',
      command: pairing ? '$_router; $_guest' : _guest,
    );
  }

  @override
  Future<RouterOnboarding> startRouterOnboarding(
    String routerId, {
    bool allowRestart = false,
  }) async {
    restartRequested = allowRestart;
    starts++;
    return RouterOnboarding(
      routerId: routerId,
      status: 'PENDING',
      allowRestart: allowRestart,
      command: _router,
      connectionConfigured: false,
    );
  }
}

void main() {
  late _Setup repo;
  late List<String> copies;
  bool denied = false;
  Future<void> open(
    WidgetTester tester, {
    bool guestOnly = false,
    bool legacy = false,
    bool sw = false,
    bool dark = false,
  }) async {
    repo = _Setup()..legacy = legacy;
    denied = false;
    copies = [];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          if (denied) throw PlatformException(code: 'denied');
          copies.add(call.arguments['text'] as String);
        }
        return null;
      },
    );
    tester.view.physicalSize = const Size(393, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      'owner_language': sw ? 'sw' : 'en',
    });
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AppController(prefs)),
          Provider<RouterSetupRepository>.value(value: repo),
        ],
        child: MaterialApp(
          theme: dark ? WashaSpotTheme.dark() : WashaSpotTheme.light(),
          home: Scaffold(
            body: guestOnly
                ? const GuestSetupSheet(routerId: 'test-router')
                : const RouterOnboardingSheet(routerId: 'test-router'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String label) async {
    final target = find.text(label);
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  for (final sw in [false, true]) {
    for (final dark in [false, true]) {
      testWidgets(
        'one paste for SSL, pairing and guest Wi-Fi sw=$sw dark=$dark',
        (tester) async {
          await open(tester, sw: sw, dark: dark);
          final ssl = sw ? 'Jumuisha usanidi wa SSL' : 'Include SSL setup';
          final copy = sw ? 'Nakili amri' : 'Copy command';
          await tap(tester, ssl);
          await tap(
            tester,
            sw ? 'Sanidi Wi-Fi ya wageni' : 'Set up guest Wi-Fi',
          );
          await tap(tester, sw ? 'Anza usanidi' : 'Start setup');
          const expected = '$_router; $_guest';
          expect(
            find.textContaining(expected),
            findsNothing,
            reason: 'Sensitive command starts collapsed',
          );
          await tap(tester, copy);
          expectSecureSetup(copies.single, expected);
          expect(copies.single, isNot(contains('\n')));
          expect(copies.single, isNot(contains('check-certificate=no')));
          expect(repo.starts, 1);
          repo.claimed = true;
          await tester.pump(const Duration(seconds: 6));
          await tester.pumpAndSettle();
          expect(find.text(copy), findsNothing);
          expect(find.textContaining(expected), findsNothing);
          await tester.pumpWidget(const SizedBox());
        },
      );
    }
  }

  for (final guestOnly in [false, true]) {
    for (final mode in ['EXTERNAL', 'BUILT_IN', 'BOTH']) {
      testWidgets('Wi-Fi selection $mode guestOnly=$guestOnly', (tester) async {
        await open(
          tester,
          guestOnly: guestOnly,
          sw: guestOnly,
          dark: guestOnly,
        );
        if (!guestOnly) await tap(tester, 'Set up guest Wi-Fi');
        final label = switch (mode) {
          'BUILT_IN' => guestOnly ? 'Wi-Fi ya ruta' : 'Built-in Wi-Fi',
          'BOTH' => guestOnly ? 'Zote mbili' : 'Both',
          _ => guestOnly ? 'AP ya nje' : 'External AP',
        };
        await tap(tester, label);
        if (mode != 'EXTERNAL') {
          expect(find.text('NJ PUBLIC INTERNET'), findsOneWidget);
          await tester.enterText(find.byType(TextField), '  Sinza Guest  ');
        } else {
          expect(find.byType(TextField), findsNothing);
        }
        await tap(tester, guestOnly ? 'Anza usanidi' : 'Start setup');
        expect(repo.selectedMode, mode);
        expect(repo.selectedName, mode == 'EXTERNAL' ? null : 'Sinza Guest');
        expect(repo.starts, 1);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }

  testWidgets('invalid Wi-Fi name blocks setup until corrected', (
    tester,
  ) async {
    await open(tester, guestOnly: true);
    await tap(tester, 'Both');
    for (final name in ['   ', 'é' * 17]) {
      await tester.enterText(find.byType(TextField), name);
      await tap(tester, 'Start setup');
      expect(find.textContaining('1–32 bytes'), findsOneWidget);
      expect(repo.starts, 0);
    }
    await tester.enterText(find.byType(TextField), 'é' * 16);
    await tap(tester, 'Start setup');
    expect(repo.starts, 1);
  });

  testWidgets('old servers keep the external AP flow', (tester) async {
    await open(tester, guestOnly: true, legacy: true);
    expect(find.text('Built-in Wi-Fi'), findsNothing);
    expect(find.textContaining('VLAN 20'), findsOneWidget);
    await tap(tester, 'Start setup');
    expect(repo.selectedMode, 'EXTERNAL');
  });

  for (final guest in [true, false]) {
    testWidgets('restart permission requires opt-in guest=$guest', (
      tester,
    ) async {
      await open(tester);
      await tap(tester, 'Allow remote restart');
      if (guest) await tap(tester, 'Set up guest Wi-Fi');
      await tap(tester, 'Start setup');
      expect(repo.restartRequested, isTrue);
      expect(repo.starts, 1);
      expect(find.text('Copy command'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('router-only command stays intact unless SSL is selected', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, 'Start setup');
    await tap(tester, 'Copy command');
    expect(copies, [_router]);
    await tap(tester, 'Include SSL setup');
    await tap(tester, 'Copy command');
    expectSecureSetup(copies.last, _router);
    await tap(tester, 'Include SSL setup');
    await tap(tester, 'Copy command');
    expect(copies.last, _router);
    expect(repo.starts, 1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('guest only enables SSL without requesting another token', (
    tester,
  ) async {
    await open(tester, guestOnly: true);
    await tap(tester, 'Include SSL setup');
    await tap(tester, 'Start setup');
    await tap(tester, 'Copy command');
    expectSecureSetup(copies.single, _guest);
    expect(repo.starts, 1);
  });

  testWidgets('clipboard denial does not report a successful copy', (
    tester,
  ) async {
    await open(tester);
    denied = true;
    await tap(tester, 'Start setup');
    await tap(tester, 'Copy command');
    expect(copies, isEmpty);
    expect(find.textContaining('Could not copy'), findsOneWidget);
    expect(find.text('Router command copied'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}
