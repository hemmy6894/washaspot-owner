// Run with: flutter test --update-goldens tool/page28_30_visual_capture_test.dart
// Fixture visuals only; API outcomes are covered by test/.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:washaspot_owner/app/app_controller.dart';
import 'package:washaspot_owner/app/washaspot_app.dart';
import 'package:washaspot_owner/core/data/owner_repositories.dart';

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
      testWidgets('pages 28–30 $language $mode', (tester) async {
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
          createOwnerApp(
            appController: controller,
            fixtureRepository: const FixtureOwnerRepository(),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byType(NavigationDestination).at(3));
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(WashaSpotApp),
          matchesGoldenFile(
            '../docs/visual_audit/current/page28_23_${language}_$mode.png',
          ),
        );
        await tester.tap(
          find.widgetWithText(
            FilledButton,
            language == 'en'
                ? 'View and reconcile payments'
                : 'Tazama na hakiki malipo',
          ),
        );
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(WashaSpotApp),
          matchesGoldenFile(
            '../docs/visual_audit/current/page29_23A_${language}_$mode.png',
          ),
        );
        await tester.tap(
          find.widgetWithText(
            FilledButton,
            language == 'en'
                ? 'Open selected payment'
                : 'Fungua malipo uliyochagua',
          ),
        );
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(WashaSpotApp),
          matchesGoldenFile(
            '../docs/visual_audit/current/page30_23B_${language}_$mode.png',
          ),
        );
      });
    }
  }
}
