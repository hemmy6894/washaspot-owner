import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:washaspot_owner/app/app_controller.dart';
import 'package:washaspot_owner/app/washaspot_theme.dart';
import 'package:washaspot_owner/core/data/owner_repositories.dart';
import 'package:washaspot_owner/features/sales/pages/agents_page.dart';
import 'package:washaspot_owner/features/sales/pages/agent_detail_page.dart';
import 'package:washaspot_owner/features/sales/pages/invite_agent_page.dart';

class _Team extends FixtureOwnerRepository {
  final keys = <String>[];
  bool fail = false, stale = false, empty = false, editable = true;
  String? error;
  String inviteState = 'PENDING_ACCEPTANCE';
  String? sentName;
  Completer<void>? wait;
  @override
  Future<AgentOptions> fetchAgentOptions() async => AgentOptions(
    {'s': 'Sinza', 'm': 'Mikocheni'},
    {
      'b': const AgentBatch('s', 'Weekday passes', 43200, 'READY'),
      'c': const AgentBatch('m', 'Weekend passes', 86400, 'READY'),
    },
  );
  OwnerAgent row(String state, {List<String>? sites, List<String>? batches}) =>
      OwnerAgent(
        agentId: state == 'ACCEPTED' ? 'a' : state,
        name: state == 'EXPIRED' ? 'Rehema' : 'Amina Juma',
        status: state == 'ACCEPTED' ? 'ACTIVE' : 'INACTIVE',
        invitationStatus: state,
        canManage: editable,
        siteIds: sites ?? ['s'],
        voucherBatchIds: batches ?? ['b'],
        email: 'amina@example.test',
      );
  @override
  Future<List<OwnerAgent>> fetchAgents() async {
    await wait?.future;
    if (error != null) throw OwnerRepositoryException(error!);
    return empty
        ? []
        : [
            for (final state in [
              'ACCEPTED',
              'REVOKED',
              'EXPIRED',
              'PENDING_ACCEPTANCE',
            ])
              row(state),
          ];
  }

  String current = 'ACCEPTED';
  @override
  Future<OwnerAgent> fetchAgent(String id) async => row(current);
  @override
  Future<OwnerAgent> createAgent({
    required String name,
    required String email,
    required List<String> siteIds,
    required List<String> voucherBatchIds,
    required String idempotencyKey,
  }) async {
    keys.add(idempotencyKey);
    sentName = name;
    await wait?.future;
    if (fail) throw const OwnerRepositoryException('networkUnavailable');
    return OwnerAgent(
      agentId: 'new',
      name: name,
      email: email,
      status: 'INACTIVE',
      siteIds: siteIds,
      invitationStatus: inviteState,
    );
  }

  List<String>? savedSites, savedBatches;
  @override
  Future<OwnerAgent> updateAgent({
    required String agentId,
    List<String>? siteIds,
    List<String>? voucherBatchIds,
    String? status,
  }) async {
    if (fail) throw const OwnerRepositoryException('networkUnavailable');
    if (stale) return row(current);
    savedSites = siteIds;
    savedBatches = voucherBatchIds;
    return OwnerAgent(
      agentId: agentId,
      name: 'Amina Juma',
      status: status ?? 'ACTIVE',
      siteIds: siteIds ?? ['s'],
      voucherBatchIds: voucherBatchIds ?? ['b'],
      invitationStatus: status == 'INACTIVE' ? 'REVOKED' : 'ACCEPTED',
    );
  }
}

Future<void> _show(
  WidgetTester t,
  _Team repo,
  Widget page, {
  bool sw = false,
  bool dark = false,
}) async {
  t.view.physicalSize = const Size(320, 680);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({'owner_language': sw ? 'sw' : 'en'});
  final app = AppController(await SharedPreferences.getInstance())
    ..setSubscriptionStatus('ACTIVE');
  await t.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: app),
        Provider<AgentRepository>.value(value: repo),
      ],
      child: MaterialApp(
        theme: dark ? WashaSpotTheme.dark() : WashaSpotTheme.light(),
        home: page,
      ),
    ),
  );
  if (repo.wait == null) await t.pumpAndSettle();
}

Future<void> tap(WidgetTester t, String text) async {
  final f = find.text(text).last;
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  const detail = AgentDetailPage(agentId: 'a');
  for (final sw in [true, false]) {
    for (final dark in [true, false]) {
      testWidgets('groups access states on narrow screen sw=$sw dark=$dark', (
        t,
      ) async {
        await _show(t, _Team(), const AgentsPage(), sw: sw, dark: dark);
        expect(
          find.text(sw ? 'Mawakala hai' : 'Active agents'),
          findsOneWidget,
        );
        expect(find.text(sw ? 'Mialiko' : 'Invitations'), findsOneWidget);
        await t.drag(find.byType(ListView), const Offset(0, -230));
        await t.pumpAndSettle();
        expect(find.text(sw ? 'Waliosimamishwa' : 'Suspended'), findsWidgets);
        expect(
          find.text(sw ? 'Mwaliko umeisha' : 'Invitation expired'),
          findsOneWidget,
        );
        expect(t.takeException(), isNull);
      });
    }
  }
  testWidgets('loading, offline retry and empty state', (t) async {
    final repo = _Team()
      ..wait = Completer<void>()
      ..error = 'networkUnavailable';
    await _show(t, repo, const AgentsPage());
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    repo.wait!.complete();
    await t.pumpAndSettle();
    expect(find.text('Could not load agents'), findsOneWidget);
    repo
      ..error = null
      ..empty = true;
    await tap(t, 'Try again');
    expect(find.text('No agents yet'), findsOneWidget);
  });
  testWidgets('denied access hides invitation action', (t) async {
    await _show(t, _Team()..error = 'permissionDenied', const AgentsPage());
    expect(find.text('Access restricted'), findsOneWidget);
    expect(find.text('Invite an agent'), findsNothing);
  });
  testWidgets('invalid, unconfirmed, retry and invite another', (t) async {
    final repo = _Team();
    await _show(t, repo, const InviteAgentPage());
    await tap(t, 'Send invitation');
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(repo.keys, isEmpty);
    await t.enterText(find.byType(TextField).first, 'Amina Juma');
    await t.enterText(find.byType(TextField).last, 'amina@example.test');
    await t.pumpAndSettle();
    await tap(t, 'Sinza');
    expect(find.text('1 selected'), findsOneWidget);
    expect(find.text('Enter a valid email address.'), findsNothing);
    repo.fail = true;
    await tap(t, 'Send invitation');
    expect(repo.keys, hasLength(1));
    repo
      ..fail = false
      ..inviteState = 'EXPIRED';
    await tap(t, 'Send invitation');
    expect(find.text('Invitation sent'), findsNothing);
    expect(repo.keys.first, repo.keys.last);
    await t.enterText(find.byType(TextField).first, 'Amina M Juma');
    repo.inviteState = 'PENDING_ACCEPTANCE';
    await tap(t, 'Send invitation');
    expect(repo.sentName, 'Amina M Juma');
    expect(repo.keys.last, isNot(repo.keys.first));
    expect(find.text('Invitation sent'), findsOneWidget);
    expect(find.text('Waiting for acceptance'), findsOneWidget);
    await tap(t, 'Invite another agent');
    expect(
      t.widget<TextField>(find.byType(TextField).first).controller!.text,
      isEmpty,
    );
    expect(find.text('0 selected'), findsOneWidget);
  });
  for (final state in ['EXPIRED', 'PENDING_ACCEPTANCE']) {
    testWidgets('$state has no restore action', (t) async {
      await _show(t, _Team()..current = state, detail);
      expect(
        find.text(
          state == 'EXPIRED' ? 'Invitation expired' : 'Waiting for acceptance',
        ),
        findsOneWidget,
      );
      expect(find.text('Restore access'), findsNothing);
      expect(find.text('Edit assignments'), findsNothing);
    });
  }
  testWidgets('read only access hides membership changes', (t) async {
    await _show(t, _Team()..editable = false, detail);
    expect(find.text('Edit assignments'), findsNothing);
    expect(find.text('Suspend access'), findsNothing);
  });
  testWidgets(
    'assignments survive stale and failed saves and confirm returned membership',
    (t) async {
      final repo = _Team()..fail = true;
      await _show(t, repo, detail);
      await tap(t, 'Edit assignments');
      await tap(t, 'Mikocheni');
      await tap(t, 'Weekend passes');
      await tap(t, 'Save changes');
      expect(
        find.text('Could not confirm changes. Try again.'),
        findsOneWidget,
      );
      repo
        ..fail = false
        ..stale = true;
      await tap(t, 'Save changes');
      expect(find.text('Changes saved'), findsNothing);
      repo.stale = false;
      await tap(t, 'Save changes');
      expect(repo.savedSites, ['s', 'm']);
      expect(repo.savedBatches, ['b', 'c']);
      expect(find.text('Changes saved'), findsOneWidget);
      expect(find.text('Sinza · Mikocheni'), findsOneWidget);
    },
  );
  testWidgets('cancel, suspend, restore preserve assignments', (t) async {
    final repo = _Team();
    await _show(t, repo, detail);
    await tap(t, 'Suspend access');
    await tap(t, 'Cancel');
    expect(find.text('Active'), findsOneWidget);
    await tap(t, 'Suspend access');
    await tap(t, 'Suspend access');
    expect(find.text('Suspended'), findsOneWidget);
    await tap(t, 'Restore access');
    await tap(t, 'Restore access');
    expect(find.text('Active'), findsOneWidget);
    expect(repo.savedSites, isNull);
    expect(repo.savedBatches, isNull);
  });
}
