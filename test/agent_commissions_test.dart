import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:washaspot_owner/app/app_controller.dart';
import 'package:washaspot_owner/app/washaspot_theme.dart';
import 'package:washaspot_owner/core/data/owner_api_client.dart';
import 'package:washaspot_owner/core/data/owner_repositories.dart';
import 'package:washaspot_owner/features/sales/pages/agent_commissions_page.dart';

Map<String, Object?> ledger({
  int rate = 1250,
  int amount = 1250,
  bool active = true,
  bool paid = false,
}) => {
  'currency': 'TZS',
  'agents': [
    {
      'agent_id': 'a1',
      'name': 'Asha Mussa',
      'active': active,
      'rate_bps': rate,
      'version': 1,
      'recorded': paid ? 1250 : 0,
      'balance': {
        'count': amount > 0 ? 10 : 0,
        'amount': amount,
        'snapshot': 'snapshot',
      },
    },
  ],
  'settlements': [
    if (paid)
      {
        'id': 'p1',
        'agent_id': 'a1',
        'amount': 1250,
        'reference': 'BANK-123',
        'created_at': '2026-12-28T05:30:00Z',
      },
  ],
};
http.Response ok(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status);
Future<void> open(
  WidgetTester t,
  http.Response Function(http.Request) answer, {
  bool sw = false,
}) async {
  t.view.physicalSize = const Size(320, 680);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({'owner_language': sw ? 'sw' : 'en'});
  FlutterSecureStorage.setMockInitialValues({
    'washaspot_owner_access_token': 'test',
  });
  final app = AppController(await SharedPreferences.getInstance());
  final repo = ApiOwnerRepository(
    OwnerApiClient(
      baseUrl: 'https://example.test',
      client: MockClient((r) async => answer(r)),
    ),
  );
  await t.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: app),
        Provider<CommissionRepository>.value(value: repo.commissions),
      ],
      child: MaterialApp(
        theme: sw ? WashaSpotTheme.dark() : WashaSpotTheme.light(),
        home: const AgentCommissionsPage(),
      ),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> tap(WidgetTester t, String label) async {
  final item = find.text(label).last;
  await t.ensureVisible(item);
  await t.pumpAndSettle();
  await t.tap(item);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('26 edits the rate without repricing earned vouchers', (t) async {
    int rate = 1250;
    await open(t, (r) {
      if (r.method == 'PATCH') {
        expect(r.url.path, '/api/v1/owner/agent-commissions/a1');
        expect(jsonDecode(r.body), {'version': 1, 'rate_bps': 875});
        rate = 875;
        return ok({'agent_id': 'a1', 'rate_bps': 875, 'version': 2});
      }
      return ok(ledger(rate: rate));
    });
    await tap(t, 'Edit rate');
    await t.enterText(find.byType(TextField), '101');
    await tap(t, 'Save rate');
    expect(find.textContaining('Enter 0–100'), findsOneWidget);
    await t.enterText(find.byType(TextField), '8,75');
    await tap(t, 'Save rate');
    expect(find.text('8.75%'), findsOneWidget);
    expect(find.text('TZS 1,250'), findsWidgets);
  });
  testWidgets(
    '26 records a reviewed payment once and shows the refreshed reference',
    (t) async {
      int calls = 0;
      await open(t, (r) {
        if (r.method == 'POST') {
          calls++;
          expect(r.url.path, '/api/v1/owner/agent-commissions/a1/settlements');
          expect(jsonDecode(r.body), {
            'amount': 1250,
            'reference': 'bank-123',
            'snapshot': 'snapshot',
            'confirmed_external_payment': true,
          });
          return ok({
            'id': 'p1',
            'agent_id': 'a1',
            'reference': 'BANK-123',
            'amount': 1250,
          }, 201);
        }
        return ok(ledger(paid: calls == 1, amount: calls == 1 ? 0 : 1250));
      });
      await tap(t, 'Record payment');
      await tap(t, 'Save record');
      expect(find.textContaining('Use 3–64'), findsOneWidget);
      await t.enterText(find.byType(TextField), 'bank-123');
      await tap(t, 'Save record');
      expect(find.text('Confirm the payment first.'), findsOneWidget);
      expect(calls, 0);
      await tap(t, 'I already paid TZS 1,250');
      await tap(t, 'Save record');
      expect(calls, 1);
      await t.scrollUntilVisible(find.textContaining('BANK-123'), 150);
      await t.pumpAndSettle();
      expect(find.textContaining('BANK-123'), findsOneWidget);
      expect(find.text('Record payment'), findsNothing);
    },
  );
  testWidgets('26 stale review is not successful', (t) async {
    await open(
      t,
      (r) => r.method == 'PATCH'
          ? ok({
              'error': {'code': 'COMMISSION_CHANGED', 'message': 'Stale'},
            }, 409)
          : ok(ledger()),
    );
    await tap(t, 'Edit rate');
    await tap(t, 'Save rate');
    expect(find.textContaining('Details changed'), findsOneWidget);
  });
  testWidgets('26 inactive account, Kiswahili dark', (t) async {
    await open(t, (r) => ok(ledger(amount: 0, active: false)), sw: true);
    expect(find.text('Hatumiki'), findsOneWidget);
    expect(find.text('Badili kiwango'), findsNothing);
    expect(find.text('Rekodi malipo'), findsNothing);
  });
  testWidgets('26 permission denied exposes no stale amounts', (t) async {
    await open(
      t,
      (r) => ok({
        'error': {'code': 'OWNER_PERMISSION_DENIED', 'message': 'No access'},
      }, 403),
    );
    expect(find.textContaining('TZS'), findsNothing);
    expect(find.text('Record payment'), findsNothing);
  });
}
