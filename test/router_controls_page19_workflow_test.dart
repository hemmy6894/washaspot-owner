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
import 'package:washaspot_owner/features/routers/pages/router_controls_page.dart';

http.Response _json(Map<String, Object?> body, [int code = 200]) =>
    http.Response(
      jsonEncode(body),
      code,
      headers: {'content-type': 'application/json'},
    );

class _ActionApiFixture {
  _ActionApiFixture({this.checkStatus = 'UNVERIFIED'});

  final String checkStatus;
  int previews = 0;
  int posts = 0;
  int checks = 0;
  String? postedKey;

  late final repository = ApiOwnerRepository(
    OwnerApiClient(
      baseUrl: 'https://api.test',
      client: MockClient((request) async {
        final path = request.url.path;
        if (request.method == 'GET' &&
            path.endsWith('/actions/impact-preview')) {
          previews++;
          expect(request.url.queryParameters['action'], 'PAUSE_GUEST_WIFI');
          return _json({
            'preview_id': 'preview-001',
            'action': 'PAUSE_GUEST_WIFI',
            'affected_active_sessions': 32,
            'impact_count_verified': false,
            'management_access_preserved': true,
            'requires_on_site_recovery': false,
            'warnings': <Object>['Count needs confirmation.'],
          });
        }
        if (request.method == 'POST' &&
            path.endsWith('/routers/router-001/actions')) {
          posts++;
          postedKey = request.headers['idempotency-key'];
          final body = jsonDecode(request.body) as Map<String, Object?>;
          expect(body['action'], 'PAUSE_GUEST_WIFI');
          expect(body['impact_preview_id'], 'preview-001');
          expect(body['confirmed'], true);
          return _json({
            'request_id': 'request-001',
            'action': 'PAUSE_GUEST_WIFI',
            'status': 'REQUESTED',
            'safe_summary': 'Server accepted the request.',
          }, 202);
        }
        if (request.method == 'GET' && path.endsWith('/actions/request-001')) {
          checks++;
          return _json({
            'request_id': 'request-001',
            'action': 'PAUSE_GUEST_WIFI',
            'status': checkStatus,
            'safe_summary': checkStatus == 'CONFIRMED'
                ? 'Router readback confirmed the change.'
                : 'Router readback is not available.',
          });
        }
        return _json({
          'error': {'code': 'NOT_FOUND', 'message': 'Missing'},
        }, 404);
      }),
    ),
  );
}

Future<void> _open(
  WidgetTester tester,
  _ActionApiFixture fixture, {
  String language = 'en',
  String mode = 'light',
}) async {
  tester.view.physicalSize = const Size(393, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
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
        Provider<RouterActionRepository>.value(value: fixture.repository),
      ],
      child: MaterialApp(
        theme: WashaSpotTheme.light(),
        darkTheme: WashaSpotTheme.dark(),
        themeMode: mode == 'dark' ? ThemeMode.dark : ThemeMode.light,
        home: const RouterControlsPage(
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

void main() {
  testWidgets(
    'shutdown has no identity or submit action with the API repository',
    (tester) async {
      final fixture = _ActionApiFixture();
      await _open(tester, fixture);
      await tester.tap(find.text('Shut down'));
      await tester.pumpAndSettle();
      expect(find.text('Test environment only'), findsOneWidget);
      expect(find.text('Verify identity'), findsNothing);
      expect(find.byType(FilledButton), findsNothing);
      expect([fixture.previews, fixture.posts, fixture.checks], [0, 0, 0]);
    },
  );
  for (final language in ['en', 'sw']) {
    for (final mode in ['light', 'dark']) {
      testWidgets('11 pause review is read only in $language $mode', (
        tester,
      ) async {
        final fixture = _ActionApiFixture();
        await _open(tester, fixture, language: language, mode: mode);
        expect(find.byType(RouterControlsPage), findsOneWidget);
        await tester.tap(find.byIcon(Icons.pause_rounded).first);
        await tester.pumpAndSettle();
        expect(fixture.previews, 1);
        expect(fixture.posts, 0);
        expect(find.textContaining('32'), findsNothing);
        expect(find.byType(BackButton), findsWidgets);
        expect(tester.takeException(), isNull);
        await tester.tap(find.byIcon(Icons.arrow_back).first);
        await tester.pumpAndSettle();
        expect(find.byType(RouterControlsPage), findsOneWidget);
      });
    }
  }

  testWidgets('13 and 36 keep one request and read its status', (tester) async {
    final fixture = _ActionApiFixture();
    await _open(tester, fixture);
    await tester.tap(find.byIcon(Icons.pause_rounded).first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Pause guest Wi-Fi'));
    await tester.pumpAndSettle();
    expect(fixture.posts, 1);
    expect(fixture.postedKey, isNotEmpty);
    expect(find.text('Request sent'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Check status'));
    await tester.pumpAndSettle();
    expect(fixture.checks, 1);
    expect(fixture.posts, 1);
    expect(find.text('Not verified'), findsOneWidget);
    expect(
      find.textContaining('Check the status before trying again'),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Check status'));
    await tester.pumpAndSettle();
    expect(fixture.checks, 2);
    expect(fixture.posts, 1);
  });

  testWidgets('pause success waits for confirmed readback', (tester) async {
    final fixture = _ActionApiFixture(checkStatus: 'CONFIRMED');
    await _open(tester, fixture);
    await tester.tap(find.byIcon(Icons.pause_rounded).first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Pause guest Wi-Fi'));
    await tester.pumpAndSettle();
    expect(find.text('Request sent'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Check status'));
    await tester.pumpAndSettle();
    expect(find.text('Guest Wi-Fi paused'), findsOneWidget);
    expect(fixture.posts, 1);
  });
}
