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
import 'package:washaspot_owner/features/sales/pages/scheduled_reports_page.dart';

const schedule = {
  'id': 's1',
  'frequency': 'WEEKLY',
  'time': '08:30',
  'format': 'PDF',
  'enabled': true,
  'report_type': 'VOUCHER',
  'version': 1,
  'next_local_date': '01/02/2027',
  'site_ids': ['loc'],
  'recipients': ['owner@example.test'],
};
Map<String, Object?> calendar({
  bool empty = false,
  String? status,
  bool hasRecipients = true,
}) => {
  'timezone': 'Africa/Dar_es_Salaam',
  'sites': [
    {'id': 'loc', 'name': 'Sinza'},
  ],
  'recipients': hasRecipients ? ['owner@example.test'] : [],
  'schedules': empty ? [] : [schedule],
  'deliveries': [
    if (status != null)
      {
        'status': status,
        'id': 'd1',
        'version': 1,
        'schedule_id': 's1',
        'attempts': 1,
        'recipient': 'owner@example.test',
        'scheduled_at': '2026-12-28T05:30:00Z',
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
        Provider<ScheduleRepository>.value(value: repo.schedules),
      ],
      child: MaterialApp(
        theme: sw ? WashaSpotTheme.dark() : WashaSpotTheme.light(),
        home: const ScheduledReportsPage(),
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
  testWidgets(
    '24B retries a failed delivery once and shows queued, never sent',
    (t) async {
      int attempts = 0;
      await open(t, (r) {
        if (r.method == 'POST') {
          expect(
            r.url.path,
            '/api/v1/owner/reports/schedules/s1/deliveries/d1/retry',
          );
          expect(jsonDecode(r.body), {'attempts': 1});
          attempts++;
          return ok({'id': 'd1', 'queued': true}, 202);
        }
        return ok(calendar(status: attempts == 0 ? 'FAILED' : 'QUEUED'));
      });
      expect(find.text('Every Monday · 08:30'), findsOneWidget);
      expect(find.text('Next · 01/02/2027'), findsOneWidget);
      await tap(t, 'Retry delivery');
      expect(attempts, 1);
      expect(find.text('Queued'), findsOneWidget);
      expect(find.text('Sent'), findsNothing);
      expect(find.text('Retry delivery'), findsNothing);
    },
  );
  testWidgets('24B hides retry for uncertain delivery in dark Kiswahili', (
    t,
  ) async {
    await open(t, (r) => ok(calendar(status: 'UNKNOWN')), sw: true);
    expect(find.text('Haijathibitishwa'), findsOneWidget);
    expect(find.text('Tuma tena'), findsNothing);
  });
  testWidgets('24B no recipient email shows one notice', (t) async {
    await open(t, (r) => ok(calendar(empty: true, hasRecipients: false)));
    expect(find.text('No schedules yet'), findsNothing);
    expect(find.text('No recipients'), findsOneWidget);
    expect(find.textContaining('verify your email'), findsNothing);
    expect(find.text('New schedule'), findsNothing);
  });

  testWidgets(
    '24E Kiswahili owners can select a recipient without verification',
    (t) async {
      await open(t, (r) => ok(calendar(empty: true)), sw: true);
      expect(find.text('Hakuna ratiba'), findsOneWidget);
      await tap(t, 'Ratiba mpya');
      await t.scrollUntilVisible(
        find.text('owner@example.test'),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await t.pumpAndSettle();
      expect(find.text('Wapokeaji wa ripoti'), findsOneWidget);
      expect(find.text('owner@example.test'), findsOneWidget);
    },
  );

  testWidgets(
    '24E a lost create response preserves the request key and saves once',
    (t) async {
      final keys = <String>[];
      await open(t, (r) {
        if (r.method == 'POST') {
          keys.add(r.headers['Idempotency-Key']!);
          final body = jsonDecode(r.body);
          expect(body['frequency'], 'WEEKLY');
          expect(body['format'], 'CSV');
          expect(body['recipients'], ['owner@example.test']);
          expect(body['site_ids'], []);
          if (keys.length == 1) return ok({}, 503);
          return ok({'id': 's1', 'version': 1});
        }
        return ok(calendar(empty: keys.length < 2));
      });
      await tap(t, 'New schedule');
      await tap(t, 'CSV');
      await t.scrollUntilVisible(
        find.text('owner@example.test'),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await t.pumpAndSettle();
      expect(find.text('Email recipients'), findsOneWidget);
      await tap(t, 'Save schedule');
      expect(find.textContaining('Change unconfirmed'), findsOneWidget);
      await tap(t, 'Save schedule');
      expect(keys.length, 2);
      expect(keys.toSet(), hasLength(1));
      expect(find.text('Edit schedule'), findsOneWidget);
    },
  );
  testWidgets('24E pause and delete submit only the reviewed version', (
    t,
  ) async {
    bool paused = false, deleted = false;
    await open(t, (r) {
      if (r.method == 'PATCH') {
        expect(jsonDecode(r.body)['enabled'], false);
        expect(jsonDecode(r.body)['version'], 1);
        paused = true;
        return ok({'id': 's1', 'version': 2});
      }
      if (r.method == 'POST') {
        expect(r.url.path, endsWith('s1/delete'));
        expect(jsonDecode(r.body)['version'], 2);
        deleted = true;
        return ok({'id': 's1', 'deleted': true});
      }
      return ok({
        ...calendar(empty: deleted),
        if (paused && !deleted)
          'schedules': [
            {...schedule, 'enabled': false, 'version': 2},
          ],
      });
    });
    await tap(t, 'Edit schedule');
    await t.scrollUntilVisible(
      find.text('Schedule active'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tap(t, 'Schedule active');
    await tap(t, 'Save schedule');
    expect(find.text('Paused'), findsOneWidget);
    await tap(t, 'Edit schedule');
    await t.scrollUntilVisible(
      find.text('Delete schedule'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tap(t, 'Delete schedule');
    expect(deleted, false);
    await tap(t, 'Delete');
    expect(deleted, true);
    expect(find.text('No schedules yet'), findsOneWidget);
  });
  testWidgets(
    '24E does not broaden a removed location or send to a stale owner',
    (t) async {
      await open(t, (r) {
        expect(r.method, 'GET');
        return ok(calendar(hasRecipients: false));
      });
      await tap(t, 'Edit schedule');
      await tap(t, 'Save schedule');
      expect(find.textContaining('Check locations'), findsOneWidget);
    },
  );
}
