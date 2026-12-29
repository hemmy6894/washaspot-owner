import 'package:material_ui/material_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:provider/provider.dart';

import 'app_controller.dart';
import 'washaspot_theme.dart';
import '../core/data/owner_repositories.dart';
import '../features/auth/pages/sign_in_page.dart';
import '../features/auth/pages/reset_password_page.dart';
import '../features/auth/pages/accept_invitation_page.dart';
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
          // Flutter's material delegate has no Kiswahili catalog in the
          // installed SDK. AppStrings provides the complete in-app translation.
          locale: const Locale('en'),
          supportedLocales: const [Locale('en')],
          localizationsDelegates: [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          home:
              !app.entryLinkConsumed &&
                  Uri.base.pathSegments.isNotEmpty &&
                  Uri.base.pathSegments.last == 'invitation' &&
                  Uri.base.queryParameters.containsKey('token')
              ? AcceptInvitationPage(token: Uri.base.queryParameters['token'])
              : app.owner == null
              ? (!app.entryLinkConsumed &&
                        Uri.base.queryParameters.containsKey('recovery_token')
                    ? ResetPasswordPage(
                        token: Uri.base.queryParameters['recovery_token'],
                      )
                    : const SignInPage())
              : const DashboardShell(),
        );
      },
    );
  }
}

MultiProvider createOwnerApp({
  required AppController appController,
  FixtureOwnerRepository? fixtureRepository,
  AuthRepository? authRepository,
  DashboardRepository? dashboardRepository,
  SubscriptionRepository? subscriptionRepository,
}) {
  final resolvedAuthRepository = authRepository ?? fixtureRepository;
  final resolvedDashboardRepository = dashboardRepository ?? fixtureRepository;
  if (resolvedAuthRepository == null || resolvedDashboardRepository == null) {
    throw ArgumentError('Owner repositories must be provided.');
  }
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AppController>.value(value: appController),
      Provider<AuthRepository>.value(value: resolvedAuthRepository),
      Provider<DashboardRepository>.value(value: resolvedDashboardRepository),
      if (subscriptionRepository != null ||
          resolvedAuthRepository is SubscriptionRepository)
        Provider<SubscriptionRepository>.value(
          value:
              subscriptionRepository ??
              resolvedAuthRepository as SubscriptionRepository,
        ),
      if (resolvedAuthRepository is RouterActionRepository)
        Provider<RouterActionRepository>.value(
          value: resolvedAuthRepository as RouterActionRepository,
        ),
      if (resolvedAuthRepository is SiteRepository)
        Provider<SiteRepository>.value(
          value: resolvedAuthRepository as SiteRepository,
        ),
      if (resolvedAuthRepository is RouterSetupRepository)
        Provider<RouterSetupRepository>.value(
          value: resolvedAuthRepository as RouterSetupRepository,
        ),
      if (resolvedAuthRepository is WifiPlanRepository)
        Provider<WifiPlanRepository>.value(
          value: resolvedAuthRepository as WifiPlanRepository,
        ),
      if (resolvedAuthRepository is VoucherRepository)
        Provider<VoucherRepository>.value(
          value: resolvedAuthRepository as VoucherRepository,
        ),
      if (resolvedAuthRepository is SalesRepository)
        Provider<SalesRepository>.value(
          value: resolvedAuthRepository as SalesRepository,
        ),
      if (resolvedAuthRepository is ApiOwnerRepository)
        Provider<ScheduleRepository>.value(
          value: resolvedAuthRepository.schedules,
        ),
      if (resolvedAuthRepository is ApiOwnerRepository)
        Provider<CommissionRepository>.value(
          value: resolvedAuthRepository.commissions,
        ),
      if (resolvedAuthRepository is ReportRepository)
        Provider<ReportRepository>.value(
          value: resolvedAuthRepository as ReportRepository,
        ),
      if (resolvedAuthRepository is AgentRepository)
        Provider<AgentRepository>.value(
          value: resolvedAuthRepository as AgentRepository,
        ),
      if (resolvedAuthRepository is OwnerSettingsRepository)
        Provider<OwnerSettingsRepository>.value(
          value: resolvedAuthRepository as OwnerSettingsRepository,
        ),
      if (resolvedAuthRepository is BandwidthRepository)
        Provider<BandwidthRepository>.value(
          value: resolvedAuthRepository as BandwidthRepository,
        ),
      ChangeNotifierProvider<SignInController>(
        create: (context) => SignInController(context.read<AuthRepository>()),
      ),
    ],
    child: const WashaSpotApp(),
  );
}
