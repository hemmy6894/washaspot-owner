// Run with: flutter test --update-goldens tool/page20_21_visual_capture_test.dart
// Visual fixture only; API behavior is covered in test/router_action_history_pages20_21_test.dart.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:washaspot_owner/app/app_controller.dart';
import 'package:washaspot_owner/app/washaspot_theme.dart';
import 'package:washaspot_owner/core/data/owner_repositories.dart';
import 'package:washaspot_owner/features/routers/pages/router_action_detail_page.dart';
import 'package:washaspot_owner/features/routers/pages/router_action_history_page.dart';

void main() {
  setUpAll(() async {
    final root =
        Platform.environment['FLUTTER_ROOT'] ??
        '/opt/homebrew/Caskroom/flutter/3.22.3/flutter';
    final fonts = '$root/bin/cache/artifacts/material_fonts';
    final roboto = FontLoader('Roboto');
    for (final name in [
      'Roboto-Regular.ttf',
      'Roboto-Medium.ttf',
      'Roboto-Bold.ttf',
    ]) {
      roboto.addFont(
        Future.value(
          ByteData.sublistView(await File('$fonts/$name').readAsBytes()),
        ),
      );
    }
    final icons = FontLoader('MaterialIcons')
      ..addFont(
        Future.value(
          ByteData.sublistView(
            await File('$fonts/MaterialIcons-Regular.otf').readAsBytes(),
          ),
        ),
      );
    await Future.wait([roboto.load(), icons.load()]);
  });

  for (final language in ['en', 'sw']) {
    for (final mode in ['light', 'dark']) {
      testWidgets('pages 20-21 $language $mode visual', (tester) async {
        tester.view.physicalSize = const Size(393, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });
        // ignore: invalid_use_of_visible_for_testing_member
        SharedPreferences.setMockInitialValues({
          'owner_language': language,
          'owner_theme': mode,
        });
        final controller = AppController(await SharedPreferences.getInstance())
          ..signIn(
            const OwnerProfile(
              businessName: 'Demo Networks',
              email: 'owner@example.test',
              initials: 'DN',
            ),
          )
          ..setSubscriptionStatus('ACTIVE');
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AppController>.value(value: controller),
              Provider<RouterActionRepository>.value(
                value: const FixtureOwnerRepository(),
              ),
            ],
            child: MaterialApp(
              theme: WashaSpotTheme.light(),
              darkTheme: WashaSpotTheme.dark(),
              themeMode: mode == 'dark' ? ThemeMode.dark : ThemeMode.light,
              home: const Scaffold(body: Text('Visual start')),
            ),
          ),
        );
        await tester.pumpAndSettle();
        Navigator.of(tester.element(find.text('Visual start'))).push<void>(
          MaterialPageRoute<void>(
            builder: (_) => const RouterActionHistoryPage(
              router: RouterSummary(
                name: 'Router 01',
                site: 'Mikocheni',
                routerId: 'fixture-router-01',
                minutesSinceReport: 1,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(RouterActionHistoryPage), findsOneWidget);
        await expectLater(
          find.byType(Scaffold).last,
          matchesGoldenFile(
            '../docs/visual_audit/current/page20_17A_${language}_$mode.png',
          ),
        );
        await tester.tap(find.byType(FilledButton));
        await tester.pumpAndSettle();
        expect(find.byType(RouterActionDetailPage), findsOneWidget);
        await expectLater(
          find.byType(Scaffold).last,
          matchesGoldenFile(
            '../docs/visual_audit/current/page21_17B_${language}_$mode.png',
          ),
        );
        await tester.tap(find.byType(TextButton).last);
        await tester.pumpAndSettle();
        expect(find.byType(RouterActionHistoryPage), findsOneWidget);
        await tester.tap(find.byType(TextButton).last);
        await tester.pumpAndSettle();
        expect(find.text('Visual start'), findsOneWidget);
      });
    }
  }
}
