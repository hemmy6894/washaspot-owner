import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:washaspot_owner/app/app_controller.dart';
import 'package:washaspot_owner/app/washaspot_app.dart';
import 'package:washaspot_owner/core/data/owner_api_client.dart';
import 'package:washaspot_owner/core/data/owner_repositories.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('01B and 01E use the public API and preserve generic wording', (
    tester,
  ) async {
    final requests = <http.Request>[];
    final repository = ApiOwnerRepository(
      OwnerApiClient(
        baseUrl: 'https://api.test',
        client: MockClient((request) async {
          requests.add(request);
          return http.Response(
            jsonEncode({
              'accepted': true,
              'message':
                  'If the account can be recovered, instructions will be sent.',
            }),
            202,
          );
        }),
      ),
    );
    await tester.pumpWidget(
      createOwnerApp(
        appController: AppController(await SharedPreferences.getInstance()),
        authRepository: repository,
        dashboardRepository: repository,
      ),
    );
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    expect(find.text('Forgot your password?'), findsOneWidget);
    expect(find.text('you@example.com'), findsOneWidget);
    await tester.enterText(
      find.byType(TextFormField).first,
      '  owner@example.test  ',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Send reset link'));
    await tester.pumpAndSettle();
    expect(find.text('Check your inbox'), findsOneWidget);
    expect(find.byIcon(Icons.mark_email_read_outlined), findsOneWidget);
    expect(
      find.text(
        'If the address matches an account, a single-use link has been sent.',
      ),
      findsOneWidget,
    );
    expect(
      find.widgetWithText(FilledButton, 'Back to sign in'),
      findsOneWidget,
    );
    expect(requests.single.url.path, '/api/v1/owner/auth/recovery-requests');
    expect(requests.single.headers.containsKey('authorization'), isFalse);
    expect(jsonDecode(requests.single.body), {'email': 'owner@example.test'});

    await tester.tap(find.text('Request a new link'));
    await tester.pumpAndSettle();
    expect(find.text('Forgot your password?'), findsOneWidget);
    expect(
      tester
          .widget<TextFormField>(find.byType(TextFormField).first)
          .controller!
          .text,
      '  owner@example.test  ',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Send reset link'));
    await tester.pumpAndSettle();
    expect(requests, hasLength(2));
    await tester.tap(find.widgetWithText(FilledButton, 'Back to sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in'), findsWidgets);
  });

  testWidgets(
    'invalid email, unaccepted response and rate limit never show 01E',
    (tester) async {
      var requestCount = 0;
      final repository = ApiOwnerRepository(
        OwnerApiClient(
          baseUrl: 'https://api.test',
          client: MockClient((_) async {
            requestCount++;
            if (requestCount == 1) {
              return http.Response('{"accepted":false}', 202);
            }
            if (requestCount == 2) {
              return http.Response(
                jsonEncode({
                  'error': {'code': 'RATE_LIMITED', 'message': 'Wait'},
                }),
                429,
              );
            }
            return http.Response('{"accepted":true}', 202);
          }),
        ),
      );
      await tester.pumpWidget(
        createOwnerApp(
          appController: AppController(await SharedPreferences.getInstance()),
          authRepository: repository,
          dashboardRepository: repository,
        ),
      );
      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'not-an-email');
      await tester.tap(find.widgetWithText(FilledButton, 'Send reset link'));
      await tester.pumpAndSettle();
      expect(requestCount, 0);
      await tester.enterText(
        find.byType(TextFormField).first,
        'owner@example.test',
      );
      for (final expected in [
        'WashaSpot returned an unexpected response.',
        'Too many attempts. Wait before trying again.',
      ]) {
        await tester.tap(find.widgetWithText(FilledButton, 'Send reset link'));
        await tester.pumpAndSettle();
        expect(find.text(expected), findsOneWidget);
        expect(find.text('Check your inbox'), findsNothing);
      }
      await tester.tap(find.widgetWithText(FilledButton, 'Send reset link'));
      await tester.pumpAndSettle();
      expect(find.text('Check your inbox'), findsOneWidget);
    },
  );

  testWidgets('loading blocks duplicate recovery requests', (tester) async {
    final response = Completer<http.Response>();
    var requestCount = 0;
    final repository = ApiOwnerRepository(
      OwnerApiClient(
        baseUrl: 'https://api.test',
        client: MockClient((_) {
          requestCount++;
          return response.future;
        }),
      ),
    );
    await tester.pumpWidget(
      createOwnerApp(
        appController: AppController(await SharedPreferences.getInstance()),
        authRepository: repository,
        dashboardRepository: repository,
      ),
    );
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'owner@example.test',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Send reset link'));
    await tester.pump();
    expect(requestCount, 1);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    response.complete(http.Response('{"accepted":true}', 202));
    await tester.pumpAndSettle();
    expect(requestCount, 1);
    expect(find.text('Check your inbox'), findsOneWidget);
  });

  for (final language in ['en', 'sw']) {
    for (final theme in ['light', 'dark']) {
      testWidgets('01B and 01E render in $language $theme', (tester) async {
        SharedPreferences.setMockInitialValues({
          'owner_language': language,
          'owner_theme': theme,
        });
        await tester.pumpWidget(
          createOwnerApp(
            appController: AppController(await SharedPreferences.getInstance()),
            fixtureRepository: const FixtureOwnerRepository(),
          ),
        );
        await tester.tap(
          find.text(
            language == 'en' ? 'Forgot password?' : 'Umesahau nenosiri?',
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(
            language == 'en'
                ? 'Forgot your password?'
                : 'Umesahau nenosiri lako?',
          ),
          findsOneWidget,
        );
        await tester.enterText(
          find.byType(TextFormField).first,
          'owner@example.test',
        );
        await tester.tap(
          find.widgetWithText(
            FilledButton,
            language == 'en'
                ? 'Send reset link'
                : 'Tuma kiungo cha kuweka upya',
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(
            language == 'en' ? 'Check your inbox' : 'Angalia kikasha chako',
          ),
          findsOneWidget,
        );
        expect(
          find.text(
            language == 'en'
                ? 'If the address matches an account, a single-use link has been sent.'
                : 'Ikiwa anwani ina akaunti, kiungo cha matumizi moja kimetumwa.',
          ),
          findsOneWidget,
        );
      });
    }
  }
}
