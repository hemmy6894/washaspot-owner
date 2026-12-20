class OwnerProfile {
  const OwnerProfile({
    required this.businessName,
    required this.email,
    required this.initials,
  });

  final String businessName;
  final String email;
  final String initials;
}

class DashboardSnapshot {
  const DashboardSnapshot({
    required this.owner,
    required this.connectedSessions,
    required this.routersOnline,
    required this.routersTotal,
    required this.wifiSalesTzs,
    required this.passesIssued,
    required this.salesBySite,
    required this.attentionRouter,
    required this.updatedMinutesAgo,
  });

  final OwnerProfile owner;
  final int connectedSessions;
  final int routersOnline;
  final int routersTotal;
  final int wifiSalesTzs;
  final int passesIssued;
  final List<SiteSales> salesBySite;
  final RouterSummary attentionRouter;
  final int updatedMinutesAgo;
}

class SiteSales {
  const SiteSales({required this.name, required this.amountTzs});

  final String name;
  final int amountTzs;
}

class RouterSummary {
  const RouterSummary({
    required this.name,
    required this.site,
    required this.minutesSinceReport,
  });

  final String name;
  final String site;
  final int minutesSinceReport;
}

class SignInChallenge {
  const SignInChallenge({required this.maskedEmail, required this.challengeId});

  final String maskedEmail;
  final String challengeId;
}

abstract interface class AuthRepository {
  Future<SignInChallenge> startSignIn({
    required String email,
    required String password,
  });

  Future<OwnerProfile> verifyEmailCode({
    required SignInChallenge challenge,
    required String code,
  });
}

abstract interface class DashboardRepository {
  Future<DashboardSnapshot> fetchDashboard(OwnerProfile owner);
}

/// Development fixtures shaped around the proposed owner API handoff.
/// This repository is injected explicitly by the app entry point.
class FixtureOwnerRepository implements AuthRepository, DashboardRepository {
  const FixtureOwnerRepository();

  @override
  Future<SignInChallenge> startSignIn({
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 420));
    if (!email.contains('@') ||
        email.startsWith('@') ||
        password.trim().isEmpty) {
      throw const OwnerRepositoryException('invalidCredentials');
    }

    final localPart = email.split('@').first;
    final maskedLocalPart = localPart.length <= 2
        ? '${localPart[0]}•'
        : '${localPart[0]}${List.filled(localPart.length - 2, '•').join()}${localPart[localPart.length - 1]}';
    return SignInChallenge(
      maskedEmail: '$maskedLocalPart@${email.split('@').last}',
      challengeId: 'fixture_challenge_01',
    );
  }

  @override
  Future<OwnerProfile> verifyEmailCode({
    required SignInChallenge challenge,
    required String code,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 420));
    if (code == '000000') {
      throw const OwnerRepositoryException('expiredCode');
    }
    if (code != '123456') {
      throw const OwnerRepositoryException('invalidCode');
    }
    return const OwnerProfile(
      businessName: 'Demo Networks',
      email: 'owner@example.test',
      initials: 'DN',
    );
  }

  @override
  Future<DashboardSnapshot> fetchDashboard(OwnerProfile owner) async {
    await Future<void>.delayed(const Duration(milliseconds: 260));
    return DashboardSnapshot(
      owner: owner,
      connectedSessions: 46,
      routersOnline: 3,
      routersTotal: 4,
      wifiSalesTzs: 68000,
      passesIssued: 31,
      salesBySite: const [
        SiteSales(name: 'Mikocheni', amountTzs: 42000),
        SiteSales(name: 'Sinza', amountTzs: 26000),
      ],
      attentionRouter: const RouterSummary(
        name: 'Sinza Router 02',
        site: 'Sinza',
        minutesSinceReport: 18,
      ),
      updatedMinutesAgo: 2,
    );
  }
}

class OwnerRepositoryException implements Exception {
  const OwnerRepositoryException(this.messageKey);

  final String messageKey;

  @override
  String toString() => messageKey;
}
