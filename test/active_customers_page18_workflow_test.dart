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
import 'package:washaspot_owner/features/routers/pages/active_customers_page.dart';

class _SessionsFixture extends FixtureOwnerRepository {
  _SessionsFixture({this.failList = false, this.failDetail = false});
  final bool failList;
  final bool failDetail;
  int listReads = 0;
  int detailReads = 0;
  String? siteFilter;

  @override
  Future<List<OwnerSession>> fetchActiveSessions({String? siteId}) async {
    listReads++;
    siteFilter = siteId;
    if (failList) throw const OwnerRepositoryException('sessionPreviewFailed');
    return super.fetchActiveSessions(siteId: siteId);
  }

  @override
  Future<OwnerSession> fetchSessionDetail(String sessionId) async {
    detailReads++;
    if (failDetail) {
      throw const OwnerRepositoryException('sessionPreviewFailed');
    }
    return super.fetchSessionDetail(sessionId);
  }
}

void main() {
  Future<void> openPage(
    WidgetTester tester,
    _SessionsFixture fixture, {
    String language = 'en',
    String mode = 'light',
  }) async {
    SharedPreferences.setMockInitialValues({
      'owner_language': language,
      'owner_theme': mode,
    });
    final prefs = await SharedPreferences.getInstance();
    final controller = AppController(prefs)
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
          Provider<DashboardRepository>.value(value: fixture),
        ],
        child: MaterialApp(
          theme: WashaSpotTheme.light(),
          darkTheme: WashaSpotTheme.dark(),
          themeMode: mode == 'dark' ? ThemeMode.dark : ThemeMode.light,
          home: const ActiveCustomersPage(
            router: RouterSummary(
              name: 'Router 01',
              site: 'Mikocheni',
              siteId: 'fixture-site-mikocheni',
              minutesSinceReport: 1,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final language in ['en', 'sw']) {
    for (final mode in ['light', 'dark']) {
      testWidgets('34 and inline 34A render $language $mode and return', (
        tester,
      ) async {
        final fixture = _SessionsFixture();
        await openPage(tester, fixture, language: language, mode: mode);
        expect(
          find.text(language == 'en' ? 'Active customers' : 'Wateja walio hai'),
          findsOneWidget,
        );
        expect(find.textContaining('G-104'), findsOneWidget);
        expect(fixture.siteFilter, 'fixture-site-mikocheni');
        expect(fixture.listReads, 1);
        await tester.tap(find.textContaining('G-104'));
        await tester.pumpAndSettle();
        expect(fixture.detailReads, 1);
        expect(
          find.text(language == 'en' ? 'Access method' : 'Njia ya ufikiaji'),
          findsOneWidget,
        );
        await tester.tap(
          find.text(
            language == 'en'
                ? 'Back to active customers'
                : 'Rudi kwa wateja walio hai',
          ),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('G-118'), findsOneWidget);
        expect(fixture.listReads, 1);
      });
    }
  }

  testWidgets('34 filter changes visible sessions without another API read', (
    tester,
  ) async {
    final fixture = _SessionsFixture();
    await openPage(tester, fixture);
    await tester.tap(find.text('Filter sessions').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Online payment'));
    await tester.pumpAndSettle();
    expect(find.textContaining('G-104'), findsOneWidget);
    expect(find.textContaining('G-118'), findsNothing);
    expect(fixture.listReads, 1);
  });

  testWidgets('34 list failure is visible', (tester) async {
    await openPage(tester, _SessionsFixture(failList: true));
    expect(find.text('Active sessions could not be loaded.'), findsWidgets);
  });

  testWidgets('34A detail failure is visible and can go back', (tester) async {
    await openPage(tester, _SessionsFixture(failDetail: true));
    await tester.tap(find.textContaining('G-104'));
    await tester.pumpAndSettle();
    expect(find.text('Session details could not be loaded.'), findsOneWidget);
    await tester.tap(find.text('Back to active customers'));
    await tester.pumpAndSettle();
    expect(find.textContaining('G-104'), findsOneWidget);
  });

  test(
    'sessions API paginates, scopes by site, and reads detail by ID',
    () async {
      FlutterSecureStorage.setMockInitialValues({
        'washaspot_owner_access_token': 'test-token',
      });
      final requests = <http.Request>[];
      final repository = ApiOwnerRepository(
        OwnerApiClient(
          baseUrl: 'https://api.test',
          client: MockClient((request) async {
            requests.add(request);
            if (request.url.path.endsWith('/sessions/session-1')) {
              return http.Response(
                jsonEncode({
                  'session_id': 'session-1',
                  'site_id': 'site-1',
                  'status': 'ACTIVE',
                  'payment_method': 'VOUCHER',
                  'remaining_seconds': 120,
                }),
                200,
              );
            }
            final page = request.url.queryParameters['page'];
            return http.Response(
              jsonEncode({
                'data': [
                  {
                    'session_id': 'session-$page',
                    'site_id': 'site-1',
                    'status': 'ACTIVE',
                    'payment_method': 'VOUCHER',
                    'remaining_seconds': 120,
                  },
                ],
                'meta': {'last_page': 2, 'total': 2},
              }),
              200,
            );
          }),
        ),
      );
      final sessions = await repository.fetchActiveSessions(siteId: 'site-1');
      expect(sessions.map((s) => s.sessionId), ['session-1', 'session-2']);
      expect(requests.length, 2);
      expect(requests.first.url.path, '/api/v1/owner/sessions');
      expect(requests.first.url.queryParameters['site_id'], 'site-1');
      expect(requests.first.url.queryParameters['status'], 'ACTIVE');
      expect(requests.last.url.queryParameters['page'], '2');
      expect(
        (await repository.fetchSessionDetail('session-1')).sessionId,
        'session-1',
      );
      expect(requests.last.url.path, '/api/v1/owner/sessions/session-1');
    },
  );
}
