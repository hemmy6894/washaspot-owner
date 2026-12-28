// Run with: flutter test --update-goldens tool/page18_visual_capture_test.dart
// Evidence capture only; the interaction assertions live in test/.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:washaspot_owner/app/app_controller.dart';
import 'package:washaspot_owner/app/washaspot_theme.dart';
import 'package:washaspot_owner/core/data/owner_repositories.dart';
import 'package:washaspot_owner/features/routers/pages/active_customers_page.dart';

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
  for (final language in ['en', 'sw']) {
    for (final mode in ['light', 'dark']) {
      testWidgets('capture page 18 $language $mode', (tester) async {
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
              Provider<DashboardRepository>.value(
                value: const FixtureOwnerRepository(),
              ),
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
        await expectLater(
          find.byType(ActiveCustomersPage),
          matchesGoldenFile(
            '../docs/visual_audit/current/page18_34_${language}_$mode.png',
          ),
        );
        await tester.tap(
          find.textContaining(language == 'en' ? 'G-104' : 'G-104'),
        );
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(ActiveCustomersPage),
          matchesGoldenFile(
            '../docs/visual_audit/current/page18_34A_${language}_$mode.png',
          ),
        );
      });
    }
  }
}
