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
  bool resumed = false;

  late final ApiOwnerRepository repository = ApiOwnerRepository(
    OwnerApiClient(
      baseUrl: 'https://api.test',
      client: MockClient((request) async {
        final path = request.url.path;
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
          expect(request.url.queryParameters['action'], 'RESUME_GUEST_WIFI');
          return _json({
            'preview_id': '00000000-0000-4000-8000-000000000080',
            'action': 'RESUME_GUEST_WIFI',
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

  for (final language in ['en', 'sw']) {
    for (final mode in ['light', 'dark']) {
      testWidgets('10 verified router uses API status in $language $mode', (
        tester,
      ) async {
        final fixture = _RouterApiFixture();
        await openPage(tester, fixture, language: language, mode: mode);
        expect(find.text('Router 01'), findsOneWidget);
        expect(
          find.text(
            language == 'en'
                ? 'Guest Wi-Fi verification passed'
                : 'Uthibitishaji wa Wi-Fi ya wageni umepita',
          ),
          findsOneWidget,
        );
        expect(find.textContaining('32 people connected'), findsNothing);
        expect(
          find.text(
            language == 'en'
                ? 'View owner-wide sessions'
                : 'Tazama watumiaji wa akaunti nzima',
          ),
          findsOneWidget,
        );
        expect(fixture.routerReads, 1);
        expect(fixture.historyReads, 1);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('17 unreachable re-reads router instead of showing a snackbar', (
    tester,
  ) async {
    final fixture = _RouterApiFixture(
      reachability: 'UNREACHABLE',
      readiness: 'NOT_VERIFIED',
      recoverOnSecondRead: true,
    );
    await openPage(tester, fixture);
    expect(find.text('Router not responding'), findsOneWidget);
    expect(find.text('We can’t reach this router right now'), findsOneWidget);
    await tester.tap(find.text('Check router status'));
    await tester.pumpAndSettle();
    expect(fixture.routerReads, 2);
    expect(find.text('Router not responding'), findsNothing);
    expect(find.text('Guest Wi-Fi verification passed'), findsOneWidget);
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
      expect(find.text('Guest Wi-Fi paused'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Review resume'));
      await tester.pumpAndSettle();
      expect(find.text('Resume guest Wi-Fi?'), findsOneWidget);
      expect(find.text('Original expiry applies'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm resume'));
      await tester.pumpAndSettle();
      expect(fixture.actionPosts, 1);
      expect(find.text('Resume confirmed'), findsNothing);
      expect(find.text('Awaiting verification'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Check status'));
      await tester.pumpAndSettle();
      expect(find.text('Resume confirmed'), findsWidgets);
      await tester.tap(find.widgetWithText(FilledButton, 'Return to router'));
      await tester.pumpAndSettle();
      expect(find.text('Guest Wi-Fi paused'), findsNothing);
      expect(find.text('Guest Wi-Fi verification passed'), findsOneWidget);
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
    expect(find.text('Router back online'), findsOneWidget);
    expect(find.text('Recovery verified'), findsOneWidget);
    await tester.tap(find.text('Open router details'));
    await tester.pumpAndSettle();
    expect(find.text('Router 01'), findsOneWidget);
    expect(find.text('Router back online'), findsNothing);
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
    expect(find.text('Router back online'), findsNothing);
    expect(find.text('Recovery verified'), findsNothing);
    expect(find.text('Guest Wi-Fi verification passed'), findsOneWidget);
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
    expect(find.text('Guest Wi-Fi paused'), findsOneWidget);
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
      expect(find.text('Guest Wi-Fi paused'), findsNothing);
      expect(find.text('Action not confirmed'), findsOneWidget);
      expect(find.text('Check router status'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await openPage(tester, _RouterApiFixture(historyDenied: true));
      expect(find.text('Router action history is unavailable'), findsOneWidget);
      expect(find.text('Check router status'), findsOneWidget);
    },
  );
}
