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
const _ssl = '/certificate/settings/set builtin-trust-anchors=trusted';

class _Setup extends FixtureOwnerRepository implements GuestSetupRepository {
  int starts = 0;
  bool claimed = false;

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
      );

  @override
  Future<RouterOnboarding> prepareGuestSetup(
    String routerId, {
    required bool pairing,
  }) async {
    starts++;
    return RouterOnboarding(
      routerId: routerId,
      status: 'PENDING',
      connectionConfigured: !pairing,
      guestSetupAvailable: true,
      testCode: 'test-only',
      command: pairing ? '$_router; $_guest' : _guest,
    );
  }

  @override
  Future<RouterOnboarding> startRouterOnboarding(String routerId) async {
    starts++;
    return RouterOnboarding(
      routerId: routerId,
      status: 'PENDING',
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
    bool sw = false,
    bool dark = false,
  }) async {
    repo = _Setup();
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
          const expected = '{ $_ssl; $_router; $_guest }';
          expect(
            find.text(expected),
            findsNothing,
            reason: 'Sensitive command starts collapsed',
          );
          await tap(tester, copy);
          expect(copies, [expected]);
          expect(copies.single, isNot(contains('\n')));
          expect(copies.single, isNot(contains('check-certificate=no')));
          expect(repo.starts, 1);
          repo.claimed = true;
          await tester.pump(const Duration(seconds: 6));
          await tester.pumpAndSettle();
          expect(find.text(copy), findsNothing);
          expect(find.text(expected), findsNothing);
          await tester.pumpWidget(const SizedBox());
        },
      );
    }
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
    expect(copies.last, '{ $_ssl; $_router }');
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
    expect(copies, ['{ $_ssl; $_guest }']);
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
