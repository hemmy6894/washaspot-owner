// Run with: flutter test --update-goldens tool/page19_visual_capture_test.dart
// Local visual fixture only. Interaction assertions live in test/.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:washaspot_owner/app/app_controller.dart';
import 'package:washaspot_owner/app/washaspot_theme.dart';
import 'package:washaspot_owner/core/data/owner_repositories.dart';
import 'package:washaspot_owner/features/routers/pages/router_controls_page.dart';

void main() {
  setUpAll(() async {
    final root =
        Platform.environment['FLUTTER_ROOT'] ??
        '/opt/homebrew/Caskroom/flutter/3.22.3/flutter';
    final fonts = '$root/bin/cache/artifacts/material_fonts';
    final roboto = FontLoader('Roboto')
      ..addFont(
        Future.value(
          ByteData.sublistView(
            await File('$fonts/Roboto-Regular.ttf').readAsBytes(),
          ),
        ),
      )
      ..addFont(
        Future.value(
          ByteData.sublistView(
            await File('$fonts/Roboto-Medium.ttf').readAsBytes(),
          ),
        ),
      )
      ..addFont(
        Future.value(
          ByteData.sublistView(
            await File('$fonts/Roboto-Bold.ttf').readAsBytes(),
          ),
        ),
      );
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

  Future<void> capture(
    WidgetTester tester,
    String id,
    String language,
    String mode,
  ) async {
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(Scaffold).last,
      matchesGoldenFile(
        '../docs/visual_audit/current/page19_${id}_${language}_$mode.png',
      ),
    );
  }

  for (final language in ['en', 'sw']) {
    for (final mode in ['light', 'dark']) {
      testWidgets('capture page 19 $language $mode', (tester) async {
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
              Provider<AuthRepository>.value(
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
            builder: (_) => const RouterControlsPage(
              router: RouterSummary(
                name: 'Router 01',
                site: 'Mikocheni',
                routerId: 'fixture-router-01',
                minutesSinceReport: 1,
              ),
            ),
          ),
        );
        await capture(tester, '11', language, mode);
        await tester.tap(find.byType(FilledButton).first);
        await capture(tester, '12', language, mode);
        await tester.tap(find.byType(FilledButton).last);
        await capture(tester, '13', language, mode);
        await tester.tap(find.byType(FilledButton).last);
        await tester.pumpAndSettle();
        await tester.tap(find.byType(FilledButton).last);
        await capture(tester, '35', language, mode);
        await tester.tap(find.byType(FilledButton).last);
        await capture(tester, '35A', language, mode);
        await tester.tap(find.byType(TextButton).last);
        await tester.pumpAndSettle();

        await tester.tap(find.byType(ListTile).at(1));
        await capture(tester, '15', language, mode);
        await tester.tap(find.byType(FilledButton).last);
        await capture(tester, '15A', language, mode);
        await tester.tap(find.byType(TextButton).last);
        await tester.pumpAndSettle();

        await tester.tap(find.byType(ListTile).at(2));
        await capture(tester, '16', language, mode);
        await tester.tap(find.byType(FilledButton).last);
        await capture(tester, '16A', language, mode);
        await tester.tap(find.byType(FilledButton).last);
        await capture(tester, '16B', language, mode);
        await tester.tap(find.byType(FilledButton).last);
        await capture(tester, '36', language, mode);
      });
    }
  }
}
