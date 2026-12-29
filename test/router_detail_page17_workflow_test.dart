import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:washaspot_owner/app/app_controller.dart';
import 'package:washaspot_owner/app/washaspot_theme.dart';
import 'package:washaspot_owner/core/data/owner_api_client.dart';
import 'package:washaspot_owner/core/data/owner_repositories.dart';
import 'package:washaspot_owner/features/routers/pages/router_detail_page.dart';
import 'package:washaspot_owner/features/routers/widgets/guest_setup_sheet.dart';

class _RouterApiFixture {
  _RouterApiFixture({
    this.reachability = 'REACHABLE',
    this.readiness = 'READY',
    this.actions = const [],
    this.historyDenied = false,
    this.recoverOnSecondRead = false,
  });

  String reachability;
  String readiness;
  List<Map<String, Object?>> actions;
  bool historyDenied;
  bool recoverOnSecondRead;
  int routerReads = 0;
  int historyReads = 0;
  int actionPosts = 0;
  String? blocked;
  bool disabledOnSubmit = false;
  int previews = 0;
  int writes = 0;
  int guestReads = 0;
  int checkReads = 0;
  final checks = <String>[];
  bool guestVerified = true;
  bool guestDenied = false;
  String guestRouter = 'router-001';
  bool resumed = false;

  late final ApiOwnerRepository repository = ApiOwnerRepository(
    OwnerApiClient(
      baseUrl: 'https://api.test',
      client: MockClient((request) async {
        final path = request.url.path;
        if (request.method != 'GET') writes++;
        if (request.method == 'GET' &&
            path == '/api/v1/owner/routers/router-001/onboarding') {
          guestReads++;
          if (guestDenied) {
            return _json({
              'error': {'code': 'OWNER_PERMISSION_DENIED'},
            }, 403);
          }
          return _json({
            'router_id': guestRouter,
            'connection_configured': true,
            'guest_setup_available': true,
            'guest_verified': guestVerified,
          });
        }
        if (request.method == 'GET' &&
            path == '/api/v1/owner/routers/router-001/verifications') {
          checkReads++;
          return _json({
            'data': [],
            'meta': {'last_page': 1},
          });
        }
        if (request.method == 'POST' &&
            path == '/api/v1/owner/routers/router-001/guest-setup') {
          return _json({'status': 'VERIFIED'});
        }
        if (request.method == 'GET' &&
            path == '/api/v1/owner/routers/router-001/connection') {
          return _json({'router_id': 'router-001', 'configured': true});
        }
        if (request.method == 'POST' &&
            path.startsWith(
              '/api/v1/owner/routers/router-001/verifications/',
            )) {
          checks.add(request.url.pathSegments.last);
          return _json({
            'verification_id': 'check-${checks.length}',
            'status': 'PASSED',
          }, 201);
        }
        if (request.method == 'GET' && path.endsWith('/routers/router-001')) {
          routerReads++;
          if (recoverOnSecondRead && routerReads >= 2) {
            reachability = 'REACHABLE';
            readiness = 'READY';
          }
          return _json({
            'router_id': 'router-001',
            'site_id': 'site-001',
            'display_name': 'Router 01',
            'private_reachability': reachability,
            'guest_readiness': readiness,
            'last_seen_at': '2026-12-27T10:12:00Z',
          });
        }
        if (request.method == 'GET' &&
            path.endsWith('/routers/router-001/actions')) {
          historyReads++;
          if (historyDenied) {
            return _json({
              'error': {'code': 'PERMISSION_DENIED', 'message': 'Denied'},
            }, 403);
          }
          return _json({
            'data': [
              if (resumed)
                {
                  'request_id': 'resume-001',
                  'action': 'RESUME_GUEST_WIFI',
                  'status': 'CONFIRMED',
                  'safe_summary': 'Resume confirmed by readback.',
                  'requested_at': '2026-12-27T10:30:00Z',
                  'confirmed_at': '2026-12-27T10:31:00Z',
                },
              ...actions,
            ],
            'meta': {'current_page': 1, 'last_page': 1},
          });
        }
        if (request.method == 'GET' &&
            path.endsWith('/actions/impact-preview')) {
          previews++;
          return _json({
            'action_available': blocked == null,
            'unavailable_reason': blocked,
            'preview_id': '00000000-0000-4000-8000-000000000080',
            'action': request.url.queryParameters['action'],
            'affected_active_sessions': 0,
            'management_access_preserved': true,
            'requires_on_site_recovery': false,
            'impact_count_verified': true,
            'warnings': <Object>[],
          });
        }
        if (request.method == 'POST' &&
            path.endsWith('/routers/router-001/actions')) {
          actionPosts++;
          if (disabledOnSubmit) {
            return _json({
              'error': {
                'code': 'ROUTER_INTEGRATION_DISABLED',
                'message': 'Unavailable',
              },
            }, 503);
          }
          expect(jsonDecode(request.body)['action'], 'RESUME_GUEST_WIFI');
          return _json({
            'request_id': 'resume-001',
            'action': 'RESUME_GUEST_WIFI',
            'status': 'REQUESTED',
            'safe_summary': 'Waiting for router confirmation.',
            'requested_at': '2026-12-27T10:30:00Z',
          }, 202);
        }
        if (request.method == 'GET' && path.endsWith('/actions/resume-001')) {
          resumed = true;
          return _json({
            'request_id': 'resume-001',
            'action': 'RESUME_GUEST_WIFI',
            'status': 'CONFIRMED',
            'safe_summary': 'Resume confirmed by readback.',
            'requested_at': '2026-12-27T10:30:00Z',
            'confirmed_at': '2026-12-27T10:31:00Z',
          });
        }
        return _json({
          'error': {'code': 'NOT_FOUND', 'message': 'Missing'},
        }, 404);
      }),
    ),
  );
}

http.Response _json(Object value, [int status = 200]) => http.Response(
  jsonEncode(value),
  status,
  headers: {'content-type': 'application/json'},
);

void main() {
  Future<void> openPage(
    WidgetTester tester,
    _RouterApiFixture fixture, {
    String language = 'en',
    String mode = 'light',
  }) async {
    FlutterSecureStorage.setMockInitialValues({});
    await const FlutterSecureStorage().write(
      key: 'washaspot_owner_access_token',
      value: 'owner-test-token',
    );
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
          Provider<AuthRepository>.value(value: fixture.repository),
          Provider<RouterSetupRepository>.value(value: fixture.repository),
          Provider<RouterActionRepository>.value(value: fixture.repository),
        ],
        child: MaterialApp(
          theme: WashaSpotTheme.light(),
          darkTheme: WashaSpotTheme.dark(),
          themeMode: mode == 'dark' ? ThemeMode.dark : ThemeMode.light,
          home: const RouterDetailPage(
            router: RouterSummary(
              name: 'Router 01',
              site: 'Mikocheni',
              minutesSinceReport: 1,
              routerId: 'router-001',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  void phone(WidgetTester tester, [Size size = const Size(390, 844)]) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.view.padding = const FakeViewPadding(bottom: 24);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);
  }

  for (final restart in [true, false]) {
    testWidgets('control blocked before confirmation reboot=$restart', (
      tester,
    ) async {
      phone(tester);
      final fixture = _RouterApiFixture()
        ..blocked = restart
            ? 'ROUTER_RESTART_DISABLED'
            : 'ROUTER_ACTIONS_DISABLED';
      await openPage(tester, fixture, mode: restart ? 'dark' : 'light');
      final name = restart ? 'Restart router' : 'Pause guest Wi-Fi';
      for (final label in ['Router controls', name]) {
        await tester.ensureVisible(find.text(label));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }
      expect(find.widgetWithText(FilledButton, name), findsNothing);
      expect(
        find.textContaining(
          restart
              ? 'Remote restart is turned off'
              : 'Router controls are unavailable',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Check availability'));
      await tester.pumpAndSettle();
      expect(fixture.previews, 2);
      expect(fixture.actionPosts, 0);
    });
  }

  testWidgets(
    'legacy disabled action cannot be resent as a verification failure',
    (tester) async {
      phone(tester);
      final fixture = _RouterApiFixture()..disabledOnSubmit = true;
      await openPage(tester, fixture);
      for (final label in ['Router controls', 'Pause guest Wi-Fi']) {
        await tester.ensureVisible(find.text(label));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.widgetWithText(FilledButton, 'Pause guest Wi-Fi'));
      await tester.pumpAndSettle();
      expect(fixture.actionPosts, 1);
      expect(find.textContaining('verification is unavailable'), findsNothing);
      expect(find.text('Check availability'), findsOneWidget);
      expect(
        find.widgetWithText(FilledButton, 'Pause guest Wi-Fi'),
        findsNothing,
      );
    },
  );

  final sheet = find.byType(GuestSetupSheet);
  Finder inSheet(String text) =>
      find.descendant(of: sheet, matching: find.text(text));

  Future<void> showGuestSheet(WidgetTester tester, {bool sw = false}) async {
    final open = find.text(sw ? 'Usanidi wa Wi-Fi' : 'Guest Wi-Fi setup');
    await tester.scrollUntilVisible(
      open,
      120,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(open);
    await tester.pumpAndSettle();
  }

  for (final language in ['en', 'sw']) {
    for (final mode in ['light', 'dark']) {
      testWidgets(
        'guest test fills the phone and refreshes on return in $language $mode',
        (tester) async {
          phone(tester);
          final sw = language == 'sw';
          final fixture = _RouterApiFixture(readiness: 'NOT_VERIFIED');
          await openPage(tester, fixture, language: language, mode: mode);
          await showGuestSheet(tester, sw: sw);
          expect(tester.getSize(sheet).width, 390);
          expect(tester.getTopLeft(sheet).dx, 0);
          final primary = find.descendant(
            of: sheet,
            matching: find.byType(FilledButton),
          );
          expect(tester.getSize(primary).width, 348);
          expect(
            inSheet(sw ? 'Wi-Fi imethibitishwa' : 'Guest Wi-Fi verified'),
            findsOneWidget,
          );
          expect(
            inSheet(sw ? 'Angalia ukaguzi wa usanidi' : 'View setup checks'),
            findsOneWidget,
          );
          expect(find.textContaining('NOT_VERIFIED'), findsNothing);
          expect(find.text('Router controls'), findsNothing);
          final back = inSheet(sw ? 'Rudi kwenye ruta' : 'Back to router');
          expect(tester.getBottomLeft(back).dy, lessThan(844 - 24));
          fixture.readiness = 'READY';
          await tester.tap(back);
          await tester.pumpAndSettle();
          expect(sheet, findsNothing);
          expect(fixture.routerReads, 2);
          expect(fixture.guestReads, 1);
          expect(fixture.writes, 0);
          expect(find.text(sw ? 'Imethibitishwa' : 'Verified'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets('10 verified router uses API status in $language $mode', (
        tester,
      ) async {
        final fixture = _RouterApiFixture();
        await openPage(tester, fixture, language: language, mode: mode);
        expect(find.text('Router 01'), findsOneWidget);
        expect(
          find.text(language == 'en' ? 'Verified' : 'Imethibitishwa'),
          findsOneWidget,
        );
        expect(find.textContaining('32 people connected'), findsNothing);
        expect(
          find.text(
            language == 'en' ? 'Connected customers' : 'Wateja waliounganishwa',
          ),
          findsOneWidget,
        );
        expect(fixture.routerReads, 1);
        expect(fixture.historyReads, 1);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('reviewing remaining checks only reads the existing router', (
    tester,
  ) async {
    phone(tester);
    final fixture = _RouterApiFixture(readiness: 'NOT_VERIFIED');
    await openPage(tester, fixture);
    await showGuestSheet(tester);
    await tester.tap(inSheet('View setup checks'));
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
    expect(find.text('Check results'), findsOneWidget);
    expect(find.text('Not checked'), findsNWidgets(3));
    expect(find.text('An installer is needed for this step'), findsNothing);
    expect(find.text('Run next check'), findsOneWidget);
    expect(find.text('Back to router'), findsOneWidget);
    expect(fixture.checkReads, 1);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(fixture.routerReads, 2);
    expect(find.text('Reachable'), findsOneWidget);
    expect(find.text('Router controls'), findsNothing);
    expect(fixture.writes, 0);
  });

  testWidgets(
    'guest popup resumes checks without pairing again or assuming readiness',
    (tester) async {
      phone(tester);
      final fixture = _RouterApiFixture(readiness: 'NOT_VERIFIED');
      await openPage(tester, fixture);
      await showGuestSheet(tester);
      await tester.tap(inSheet('View setup checks'));
      await tester.pumpAndSettle();
      expect(fixture.writes, 0);
      for (final label in [
        'Run next check',
        'Run next check',
        'Run next check',
      ]) {
        await tester.tap(find.widgetWithText(FilledButton, label));
        await tester.pumpAndSettle();
      }
      expect(fixture.checks, [
        'private-reachability',
        'guest-sign-in',
        'accounting',
      ]);
      expect(fixture.writes, 3);
      await tester.tap(find.widgetWithText(FilledButton, 'Open router'));
      await tester.pumpAndSettle();
      expect(fixture.routerReads, 2);
      // No controls until the refreshed router record itself reports READY.
      expect(find.text('Router controls'), findsNothing);
      expect(find.text('View setup checks'), findsOneWidget);
    },
  );

  testWidgets(
    'ready router offers one return button and refreshes on outside dismissal',
    (tester) async {
      phone(tester, const Size(320, 568));
      final fixture = _RouterApiFixture();
      await openPage(tester, fixture);
      await showGuestSheet(tester);
      expect(tester.getSize(sheet).width, 320);
      expect(inSheet('View setup checks'), findsNothing);
      expect(inSheet('Back to router'), findsOneWidget);
      await tester.tapAt(const Offset(30, 50));
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
      expect(fixture.routerReads, 2);
      expect(fixture.writes, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('guest test rejects another router and retries a denied read', (
    tester,
  ) async {
    phone(tester);
    final fixture = _RouterApiFixture(readiness: 'NOT_VERIFIED')
      ..guestDenied = true;
    await openPage(tester, fixture);
    await showGuestSheet(tester);
    expect(inSheet('Guest Wi-Fi verified'), findsNothing);
    expect(inSheet('Start setup'), findsNothing);
    fixture.guestDenied = false;
    fixture.guestRouter = 'other-router';
    await tester.tap(inSheet('Check guest access'));
    await tester.pumpAndSettle();
    expect(inSheet('Guest Wi-Fi verified'), findsNothing);
    expect(inSheet('Start setup'), findsNothing);
    fixture.guestRouter = 'router-001';
    await tester.tap(inSheet('Check guest access'));
    await tester.pumpAndSettle();
    expect(inSheet('Guest Wi-Fi verified'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
    expect(fixture.routerReads, 2);
    expect(fixture.writes, 0);
  });

  testWidgets('status-only setup response requires router-specific evidence', (
    tester,
  ) async {
    phone(tester);
    final fixture = _RouterApiFixture(readiness: 'NOT_VERIFIED')
      ..guestVerified = false;
    await openPage(tester, fixture);
    await showGuestSheet(tester);
    await tester.tap(inSheet('Start setup'));
    await tester.pumpAndSettle();
    expect(fixture.writes, 1);
    expect(fixture.guestReads, 2);
    expect(inSheet('Guest Wi-Fi verified'), findsNothing);
    expect(find.textContaining('Waiting for a guest sign-in'), findsOneWidget);
    expect(inSheet('Start setup'), findsNothing);
    fixture.guestVerified = true;
    await tester.tap(inSheet('Check guest access'));
    await tester.pumpAndSettle();
    expect(inSheet('Guest Wi-Fi verified'), findsOneWidget);
    expect(fixture.writes, 1);
  });

  testWidgets('17 unreachable re-reads router instead of showing a snackbar', (
    tester,
  ) async {
    final fixture = _RouterApiFixture(
      reachability: 'UNREACHABLE',
      readiness: 'NOT_VERIFIED',
      recoverOnSecondRead: true,
    );
    await openPage(tester, fixture);
    expect(find.text('Router unreachable'), findsOneWidget);
    expect(find.text('Check power and the internet cable.'), findsOneWidget);
    await tester.ensureVisible(find.text('Check connection'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check connection'));
    await tester.pumpAndSettle();
    expect(fixture.routerReads, 2);
    expect(find.text('Router unreachable'), findsNothing);
    expect(find.text('Verified'), findsOneWidget);
  });

  testWidgets(
    '14 paused state reviews resume once and waits for confirmation',
    (tester) async {
      final fixture = _RouterApiFixture(
        actions: [
          {
            'request_id': 'pause-001',
            'action': 'PAUSE_GUEST_WIFI',
            'status': 'CONFIRMED',
            'safe_summary': 'Pause confirmed by readback.',
            'requested_at': '2026-12-27T10:00:00Z',
            'confirmed_at': '2026-12-27T10:01:00Z',
          },
        ],
      );
      await openPage(tester, fixture);
      expect(find.text('Guest access paused'), findsOneWidget);
      await tester.ensureVisible(find.text('Review resume'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Review resume'));
      await tester.pumpAndSettle();
      expect(find.text('Review request'), findsOneWidget);
      expect(
        find.text('New guests can sign in once confirmed.'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Resume Wi-Fi'));
      await tester.pumpAndSettle();
      expect(fixture.actionPosts, 1);
      expect(find.text('Resume confirmed'), findsNothing);
      expect(find.text('Pending'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Check status'));
      await tester.pumpAndSettle();
      expect(find.text('Resume confirmed'), findsWidgets);
      await tester.tap(find.widgetWithText(FilledButton, 'Back to router'));
      await tester.pumpAndSettle();
      expect(find.text('Guest access paused'), findsNothing);
      expect(find.text('Verified'), findsOneWidget);
      expect(fixture.actionPosts, 1);
    },
  );

  testWidgets('15B reboot verified needs later private check', (tester) async {
    final fixture = _RouterApiFixture(
      actions: [
        {
          'request_id': 'reboot-001',
          'action': 'REBOOT',
          'status': 'CONFIRMED',
          'safe_summary': 'Readback confirmed.',
          'requested_at': '2026-12-27T09:00:00Z',
          'confirmed_at': '2026-12-27T09:01:00Z',
        },
      ],
    );
    await openPage(tester, fixture);
    expect(find.text('Back online'), findsOneWidget);
    expect(find.text('Restart confirmed by the router.'), findsOneWidget);
    await tester.ensureVisible(find.text('Router controls'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Router controls'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Router 01'), findsOneWidget);
    expect(find.text('Back online'), findsNothing);
  });

  testWidgets('15B stays hidden without a check after reboot confirmation', (
    tester,
  ) async {
    final fixture = _RouterApiFixture(
      actions: [
        {
          'request_id': 'reboot-too-recent',
          'action': 'REBOOT',
          'status': 'CONFIRMED',
          'safe_summary': 'Command readback confirmed.',
          'requested_at': '2026-12-27T10:12:30Z',
          'confirmed_at': '2026-12-27T10:13:00Z',
        },
      ],
    );
    await openPage(tester, fixture);
    expect(find.text('Back online'), findsNothing);
    expect(find.text('Restart confirmed by the router.'), findsNothing);
    expect(find.text('Verified'), findsOneWidget);
  });

  testWidgets('pending resume cannot create a second resume request', (
    tester,
  ) async {
    final fixture = _RouterApiFixture(
      actions: [
        {
          'request_id': 'resume-pending',
          'action': 'RESUME_GUEST_WIFI',
          'status': 'UNVERIFIED',
          'safe_summary': 'Outcome unknown.',
          'requested_at': '2026-12-27T10:20:00Z',
        },
        {
          'request_id': 'pause-confirmed',
          'action': 'PAUSE_GUEST_WIFI',
          'status': 'CONFIRMED',
          'safe_summary': 'Pause confirmed.',
          'requested_at': '2026-12-27T10:00:00Z',
          'confirmed_at': '2026-12-27T10:01:00Z',
        },
      ],
    );
    await openPage(tester, fixture);
    expect(find.text('Guest access paused'), findsOneWidget);
    expect(find.text('Action not confirmed'), findsOneWidget);
    expect(find.text('Check router status'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Review resume'), findsNothing);
    expect(fixture.actionPosts, 0);
  });

  testWidgets(
    'unverified action and unavailable history do not claim success',
    (tester) async {
      final fixture = _RouterApiFixture(
        actions: [
          {
            'request_id': 'pause-pending',
            'action': 'PAUSE_GUEST_WIFI',
            'status': 'UNVERIFIED',
            'safe_summary': 'Outcome unknown.',
            'requested_at': '2026-12-27T10:00:00Z',
          },
        ],
      );
      await openPage(tester, fixture);
      expect(find.text('Guest access paused'), findsNothing);
      expect(find.text('Action not confirmed'), findsOneWidget);
      expect(find.text('Check router status'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await openPage(tester, _RouterApiFixture(historyDenied: true));
      expect(find.text('Router action history is unavailable'), findsOneWidget);
      expect(find.text('Check router status'), findsOneWidget);
    },
  );
}
