import 'package:material_ui/material_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:provider/provider.dart';

import 'app_controller.dart';
import 'washaspot_theme.dart';
import '../core/data/owner_repositories.dart';
import '../features/auth/pages/sign_in_page.dart';
import '../features/auth/auth_controller.dart';
import '../features/dashboard/pages/dashboard_page.dart';

class WashaSpotApp extends StatelessWidget {
  const WashaSpotApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppController>(
      builder: (context, app, _) {
        return MaterialApp(
          title: 'WashaSpot Owner',
          debugShowCheckedModeBanner: false,
          theme: WashaSpotTheme.light(),
          darkTheme: WashaSpotTheme.dark(),
          themeMode: app.themeMode,
          locale: const Locale('en'),
          supportedLocales: const [Locale('en')],
          localizationsDelegates: [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          home: app.owner == null
              ? const SignInPage()
              : const DashboardShell(),
        );
      },
    );
  }
}

MultiProvider createOwnerApp({
  required AppController appController,
  required FixtureOwnerRepository fixtureRepository,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AppController>.value(value: appController),
      Provider<AuthRepository>.value(value: fixtureRepository),
      Provider<DashboardRepository>.value(value: fixtureRepository),
      ChangeNotifierProvider<SignInController>(
        create: (context) => SignInController(context.read<AuthRepository>()),
      ),
    ],
    child: const WashaSpotApp(),
  );
}
