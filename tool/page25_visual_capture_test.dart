// Run with: flutter test --update-goldens tool/page25_visual_capture_test.dart
// Visual fixture only; API outcomes are covered in test/.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:washaspot_owner/app/app_controller.dart';
import 'package:washaspot_owner/app/washaspot_app.dart';
import 'package:washaspot_owner/core/data/owner_repositories.dart';
import 'package:washaspot_owner/features/plans/pages/bandwidth_profile_page.dart';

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
      testWidgets('page 25 $language $mode visual', (tester) async {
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
        await tester.tap(find.byType(NavigationDestination).at(2));
        await tester.pumpAndSettle();
        await tester.tap(find.text(
          language == 'en'
              ? 'Manage bandwidth profiles'
              : 'Simamia profaili za kasi',
        ));
        await tester.pumpAndSettle();
        expect(find.byType(BandwidthProfilePage), findsOneWidget);
        await expectLater(
          find.byType(Scaffold).last,
          matchesGoldenFile(
            '../docs/visual_audit/current/page25_21_${language}_$mode.png',
          ),
        );
        await tester.tap(find.byType(FilledButton));
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(Scaffold).last,
          matchesGoldenFile(
            '../docs/visual_audit/current/page25_21A_${language}_$mode.png',
          ),
        );
        await tester.tap(find.text(
          language == 'en' ? 'Back to profile' : 'Rudi kwenye profaili',
        ));
        await tester.pumpAndSettle();
        await tester.tap(find.text(
          language == 'en' ? 'View policy history' : 'Tazama historia ya sera',
        ));
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(Scaffold).last,
          matchesGoldenFile(
            '../docs/visual_audit/current/page25_21B_${language}_$mode.png',
          ),
        );
      });
    }
  }
}
