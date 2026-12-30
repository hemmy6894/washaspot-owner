import 'dart:math' as math;
import 'dart:typed_data';

import 'owner_api_client.dart';

part 'report_schedules.dart';
part 'agent_commissions.dart';

class OwnerProfile {
  const OwnerProfile({
    required this.businessName,
    required this.email,
    required this.initials,
    this.ownerId,
    this.membershipId,
    this.countryCode,
    this.timezone,
    this.roles = const [],
  });

  final String businessName;
  final String email;
  final String initials;
  final String? ownerId;
  final String? membershipId;
  final String? countryCode;
  final String? timezone;
  final List<String> roles;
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
    this.salesRestricted = false,
    required this.attentionRouter,
    required this.updatedMinutesAgo,
    this.subscriptionStatus = 'ACTIVE',
    this.siteCount,
    this.staleRouterCount,
    this.setupComplete,
    this.nextSetupStep,
  });

  final OwnerProfile owner;
  final int? connectedSessions;
  final int routersOnline;
  final int routersTotal;
  final int? wifiSalesTzs;
  final int? passesIssued;
  final List<SiteSales>? salesBySite;
  final bool salesRestricted;
  final RouterSummary? attentionRouter;
  final int updatedMinutesAgo;
  final String subscriptionStatus;
  final int? siteCount;
  final int? staleRouterCount;
  final bool? setupComplete;
  final String? nextSetupStep;

  bool get hasActiveSubscription => subscriptionStatus == 'ACTIVE';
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
    this.routerId,
    this.siteId,
  });

  final String name;
  final String site;
  final int minutesSinceReport;
  final String? routerId;
  final String? siteId;
}

class RouterActionSnapshot {
  const RouterActionSnapshot({
    required this.requestId,
    required this.action,
    required this.status,
    required this.safeSummary,
    this.errorCode,
    this.requestedAt,
    this.confirmedAt,
  });

  final String requestId;
  final String action;
  final String status;
  final String safeSummary;
  final String? errorCode;
  final String? requestedAt;
  final DateTime? confirmedAt;
}

class RouterActionImpactPreview {
  const RouterActionImpactPreview({
    required this.previewId,
    required this.action,
    required this.affectedActiveSessions,
    required this.managementAccessPreserved,
    required this.requiresOnSiteRecovery,
    required this.impactCountVerified,
    this.blockedReason,
    required this.warnings,
  });

  final String previewId;
  final String action;
  final int affectedActiveSessions;
  final bool managementAccessPreserved;
  final bool requiresOnSiteRecovery;
  final String? blockedReason;
  final bool impactCountVerified;
  final List<String> warnings;
}

abstract interface class RouterActionRepository {
  Future<List<RouterActionSnapshot>> fetchRouterActionHistory({
    required String routerId,
  });

  Future<RouterActionImpactPreview> fetchRouterActionImpact({
    required String routerId,
    required String action,
  });

  Future<RouterActionSnapshot> requestRouterAction({
    required String routerId,
    required String action,
    required String impactPreviewId,
    required String idempotencyKey,
  });

  Future<RouterActionSnapshot> fetchRouterActionStatus({
    required String routerId,
    required String requestId,
  });
}

class OwnerSite {
  const OwnerSite({
    required this.siteId,
    required this.name,
    required this.status,
    required this.timeZone,
    this.guestWifiName,
    this.routerCount,
    this.onlineRouterCount,
    this.accessPointCount,
    this.activeSessionCount,
    this.routers,
    this.accessPoints,
  });

  final String siteId;
  final String name;
  final String status;
  final String timeZone;
  final String? guestWifiName;
  final int? routerCount;
  final int? onlineRouterCount;
  final int? accessPointCount;
  final int? activeSessionCount;
  final List<OwnerRouter>? routers;
  final List<OwnerAccessPoint>? accessPoints;
}

class OwnerAccessPoint {
  const OwnerAccessPoint({
    required this.apId,
    required this.name,
    required this.compatibility,
    required this.status,
    this.deviceType,
    this.lastSeenAt,
  });

  final String apId;
  final String name;
  final String compatibility;
  final String status;
  final String? deviceType;
  final DateTime? lastSeenAt;
}

abstract interface class SiteRepository {
  Future<List<OwnerSite>> fetchSites();
  Future<void> updateSite({
    required String siteId,
    required String name,
    required String timeZone,
    required String guestWifiName,
  });
  Future<OwnerSite> fetchSite(String siteId);
  Future<List<OwnerAccessPoint>> fetchSiteAccessPoints(String siteId);
  Future<OwnerAccessPoint> fetchAccessPoint({
    required String siteId,
    required String apId,
  });
  Future<OwnerAccessPoint> registerAccessPoint({
    required String siteId,
    required String name,
    required String deviceType,
    required String idempotencyKey,
  });
  Future<Map<String, Object?>> fetchSiteUptime({
    required String siteId,
    required DateTime from,
    required DateTime to,
  });
  Future<OwnerSite> createSite({
    required String name,
    required String timeZone,
    String? guestWifiName,
    String? address,
    required String idempotencyKey,
  });
}

class OwnerRouter {
  const OwnerRouter({
    required this.routerId,
    required this.siteId,
    required this.displayName,
    required this.status,
    this.model,
    this.guestReadiness,
    this.guestSignInsPaused,
    this.lastSeenAt,
    this.reporting,
    this.activeSessionCount,
    this.guestWifiName,
    this.alreadyRegistered = false,
  });

  final String routerId;
  final String siteId;
  final String displayName;
  final String status;
  final String? model;
  final String? guestReadiness;
  final bool? guestSignInsPaused;
  final DateTime? lastSeenAt;
  final bool? reporting;
  final int? activeSessionCount;
  final String? guestWifiName;
  final bool alreadyRegistered;
}

class RouterConnection {
  const RouterConnection({
    required this.routerId,
    required this.configured,
    this.managementIp,
    this.username,
    this.serialNumber,
    this.wireguardPublicKey,
    this.peerStatus,
    this.serverPublicKey,
    this.endpointHost,
    this.endpointPort,
    this.serverIp,
  });

  final String routerId;
  final bool configured;
  final String? managementIp;
  final String? username;
  final String? serialNumber;
  final String? wireguardPublicKey;
  final String? peerStatus;
  final String? serverPublicKey;
  final String? endpointHost;
  final int? endpointPort;
  final String? serverIp;
}

class RouterOnboarding {
  const RouterOnboarding({
    required this.routerId,
    required this.status,
    required this.connectionConfigured,
    this.automaticSetupAvailable,
    this.restartSetupAvailable = false,
    this.allowRestart = false,
    this.guestSetupAvailable = false,
    this.guestVerified = false,
    this.wifiModes = const [],
    this.wifiMode = 'EXTERNAL',
    this.wifiSsid,
    this.testCode,
    this.managementIp,
    this.expiresAt,
    this.lastErrorCode,
    this.command,
  });

  final String routerId;
  final String status;
  final bool connectionConfigured;
  final bool? automaticSetupAvailable;
  final bool restartSetupAvailable;
  final bool allowRestart;
  final bool guestSetupAvailable;
  final bool guestVerified;
  final List<String> wifiModes;
  final String wifiMode;
  final String? wifiSsid;
  final String? testCode;
  final String? managementIp;
  final String? expiresAt;
  final String? lastErrorCode;
  final String? command;
}

abstract interface class GuestSetupRepository {
  Future<RouterOnboarding> prepareGuestSetup(
    String routerId, {
    required bool pairing,
    bool allowRestart = false,
    String wifiMode = 'EXTERNAL',
    String? wifiSsid,
  });
}

abstract interface class RouterSetupRepository {
  Future<OwnerRouter> fetchRouter(String routerId);

  Future<List<RouterVerification>> fetchCurrentVerifications(String routerId);

  Future<RouterOnboarding> fetchRouterOnboarding(String routerId);

  Future<RouterOnboarding> startRouterOnboarding(String routerId, {bool allowRestart = false});

  Future<RouterConnection> fetchRouterConnection(String routerId);

  Future<RouterConnection> configureRouterConnection({
    required String routerId,
    required String managementIp,
    required String username,
    required String password,
    required String serialNumber,
    String? wireguardPublicKey,
  });

  Future<OwnerRouter> registerRouter({
    required String siteId,
    required String displayName,
    required String model,
    String? serialNumber,
    required String idempotencyKey,
  });

  Future<RouterVerification> requestPrivateReachability({
    required String routerId,
    required String idempotencyKey,
  });

  Future<RouterVerification> requestVerification({
    required String routerId,
    required String kind,
    required String idempotencyKey,
  });

  Future<RouterVerification> fetchVerification({
    required String routerId,
    required String verificationId,
  });
}

class OwnerWifiPlan {
  const OwnerWifiPlan({
    required this.planId,
    required this.siteId,
    required this.name,
    required this.priceAmount,
    required this.currency,
    required this.durationSeconds,
    required this.enabled,
    this.bandwidthProfileId,
    this.siteName,
    this.bandwidthProfileName,
    this.guestWifiName,
    this.voucherIssuanceEnabled = false,
    this.accessChannel = 'BOTH',
    this.detailTitle,
  });

  final String planId;
  final String siteId;
  final String name;
  final int priceAmount;
  final String currency;
  final int durationSeconds;
  final bool enabled;
  final String? bandwidthProfileId;
  final String? siteName;
  final String? bandwidthProfileName;
  final String? guestWifiName;
  final bool voucherIssuanceEnabled;
  final String accessChannel;
  final String? detailTitle;
}

enum GatewayAction { connect, disable, enable, disconnect }

class CustomerPaymentSettings {
  const CustomerPaymentSettings({
    required this.id,
    required this.status,
    required this.canManage,
    required this.enabled,
    required this.paymentConfirmed,
    required this.vouchers,
    required this.canIssue,
  });

  final String? id;
  final String status;
  final bool canManage, enabled, paymentConfirmed, vouchers, canIssue;

  factory CustomerPaymentSettings.fromJson(Map<String, Object?> json) {
    final gateway = json['gateway'];
    if (gateway is! Map<String, Object?> ||
        json['default_provider'] != 'PALMPESA' ||
        json['payment_method'] != 'MOBILE_MONEY' ||
        gateway['enabled'] is! bool ||
        gateway['payment_confirmed'] is! bool ||
        gateway['can_manage'] is! bool ||
        json['voucher_enabled'] is! bool ||
        json['voucher_available'] is! bool ||
        !const {
          'DISCONNECTED',
          'READY',
          'UNAVAILABLE',
          'PENDING_APPROVAL',
          'PAUSED',
          'REPLACE_KEYS',
        }.contains(gateway['status']) ||
        (gateway['status'] == 'DISCONNECTED'
            ? gateway['id'] != null
            : (gateway['id'] is! String ||
                  (gateway['id'] as String).isEmpty)) ||
        (gateway['status'] == 'READY') != json['online_payment_enabled'] ||
        (gateway['status'] == 'READY' && gateway['enabled'] != true)) {
      throw const OwnerRepositoryException('integrationsLoadFailed');
    }
    return CustomerPaymentSettings(
      id: gateway['id'] as String?,
      status: gateway['status'] as String,
      enabled: gateway['enabled'] == true,
      canManage: gateway['can_manage'] == true,
      paymentConfirmed: gateway['payment_confirmed'] == true,
      vouchers: json['voucher_enabled'] == true,
      canIssue: json['voucher_available'] == true,
    );
  }
}

abstract interface class CustomerPaymentsRepository {
  Future<CustomerPaymentSettings> customerPayments({bool? vouchers});
  Future<CustomerPaymentSettings> changeGuestGateway({
    required GatewayAction action,
    required String? gatewayId,
    required String password,
    String? token,
    String? signingSecret,
  });
}

abstract interface class VoucherIssuer {
  Future<OwnerVoucherBatch> issueBatch(OwnerWifiPlan plan, int quantity);
  Future<Map<String, Object?>> voucherPreference({bool? enabled});
}

abstract interface class PlanEditor {
  Future<OwnerWifiPlan> editPlan(String id, Map<String, Object?> values);
}

abstract interface class WifiPlanRepository {
  Future<List<OwnerWifiPlan>> fetchPlans();
  Future<OwnerWifiPlan> fetchPlan(String planId);
  Future<OwnerWifiPlan> createPlan({
    required String siteId,
    required String name,
    required int priceAmount,
    required int durationSeconds,
    required bool enabled,
    required String idempotencyKey,
  });
}

class OwnerBandwidthProfile {
  const OwnerBandwidthProfile({
    required this.profileId,
    required this.name,
    required this.downloadKbps,
    required this.uploadKbps,
    required this.status,
  });
  final String profileId;
  final String name;
  final int downloadKbps;
  final int uploadKbps;
  final String status;
}

abstract interface class BandwidthRepository {
  Future<List<OwnerBandwidthProfile>> fetchBandwidthProfiles();
  Future<OwnerBandwidthProfile> createBandwidthProfile({
    required String name,
    required int downloadKbps,
    required int uploadKbps,
    required String idempotencyKey,
  });
  Future<OwnerBandwidthProfile> updateBandwidthProfile({
    required String profileId,
    String? name,
    int? downloadKbps,
    int? uploadKbps,
  });
  Future<Map<String, Object?>> previewBandwidthApplication({
    required String planId,
    required String profileId,
  });
  Future<List<Map<String, Object?>>> fetchBandwidthApplicationHistory(
    String planId,
  );
}

class OwnerVoucherBatch {
  static const sizes = [20, 30, 60, 100];

  const OwnerVoucherBatch({
    required this.batchId,
    required this.siteId,
    required this.planId,
    required this.status,
    required this.voucherCount,
    required this.requestedQuantity,
    this.redeemedCount,
    this.unusedCount,
    this.revokedCount,
    this.createdAt,
    this.planName,
    this.priceAmount,
    this.currency,
    this.durationSeconds,
    this.errorCode,
  });

  final String batchId;
  final String siteId;
  final String planId;
  final String status;
  final int voucherCount;
  final int requestedQuantity;
  final int? redeemedCount;
  final int? unusedCount;
  final int? revokedCount;
  final DateTime? createdAt;
  final String? planName, currency;
  final int? priceAmount, durationSeconds;
  final String? errorCode;

  bool get isReady =>
      status == 'READY' &&
      voucherCount > 0 &&
      voucherCount == requestedQuantity;
}

class OwnerVoucherExport {
  const OwnerVoucherExport({
    required this.exportId,
    required this.batchId,
    required this.status,
    this.downloadPath,
    this.errorCode,
  });

  final String exportId;
  final String batchId;
  final String status;
  final String? downloadPath;
  final String? errorCode;
}

class OwnerVoucherRevocation {
  const OwnerVoucherRevocation({
    required this.revocationId,
    required this.batchId,
    required this.status,
    required this.requestedCount,
    required this.revokedCount,
    this.errorCode,
  });

  final String revocationId;
  final String batchId;
  final String status;
  final int requestedCount;
  final int revokedCount;
  final String? errorCode;
}

abstract interface class VoucherRepository {
  Future<List<OwnerVoucherBatch>> fetchVoucherBatches();
  Future<OwnerVoucherBatch> fetchVoucherBatch(String batchId);
  Future<List<Map<String, String>>> fetchIssuedVoucherCodes(String batchId);
  Future<OwnerVoucherExport> createPdfExport({
    required String batchId,
    required String idempotencyKey,
  });
  Future<OwnerVoucherExport> fetchPdfExportStatus({
    required String batchId,
    required String exportId,
  });
  Future<Uint8List> downloadPdfExport({
    required String batchId,
    required String exportId,
  });
  Future<OwnerVoucherRevocation> requestUnusedRevocation({
    required String batchId,
    required String idempotencyKey,
  });
  Future<OwnerVoucherRevocation> fetchRevocationStatus({
    required String batchId,
    required String revocationId,
  });
}

class OwnerGuestSale {
  const OwnerGuestSale({
    required this.saleId,
    required this.status,
    required this.amount,
    required this.currency,
    required this.paymentMethod,
    this.createdAt,
    this.refundStatus,
    this.siteName,
    this.localTime,
    this.businessDate,
    this.siteId,
    this.provider,
    this.planId,
    this.packageName,
    this.durationSeconds,
  });

  final String saleId;
  final String status;
  final int amount;
  final String currency;
  final String paymentMethod;
  final String? provider;
  final String? planId;
  final String? packageName;
  final int? durationSeconds;
  final String? siteId;
  final DateTime? createdAt;
  final String? refundStatus;
  bool get hasRefundActivity => const {
    'REQUESTED', 'PROCESSING', 'PENDING', 'RECONCILIATION_REQUIRED',
    'CONFIRMED', 'FAILED', 'REJECTED',
  }.contains(refundStatus);
  final String? siteName;
  final DateTime? localTime;
  final String? businessDate;
}

class OwnerSalesSummary {
  const OwnerSalesSummary({required this.confirmedAmount, this.settledAmount, this.pendingCount, this.refundCount, this.latest = const []});
  final List<OwnerGuestSale> latest;

  final int confirmedAmount;
  final int? settledAmount;
  final int? pendingCount;
  final int? refundCount;
}

class OwnerSalesPage {
  const OwnerSalesPage({required this.sales, required this.hasMore});

  final List<OwnerGuestSale> sales;
  final bool hasMore;
}

abstract interface class SalesRepository {
  Future<List<OwnerGuestSale>> fetchGuestSales({String? status});
  Future<OwnerSalesPage> fetchGuestSalesPage({
    String? status,
    bool refunds = false,
    bool today = false,
    required int page,
  });
  Future<OwnerGuestSale> fetchGuestSale(String saleId);
  Future<OwnerSalesSummary> fetchTodaySalesSummary();
}

class ReportLocation {
  const ReportLocation(this.id, this.name, this.routers);

  final String id;
  final String name;
  final Map<String, String> routers;
}

class ReportFilters {
  const ReportFilters(this.today, this.locations);

  final DateTime today;
  final List<ReportLocation> locations;

  factory ReportFilters.fromJson(Map<String, Object?> json) => ReportFilters(
    DateTime.parse(json['today'] as String),
    [
      for (final site in (json['sites'] as List).cast<Map<String, dynamic>>())
        ReportLocation(site['id'] as String, site['name'] as String, {
          for (final router in (site['routers'] as List).cast<Map<String, dynamic>>())
            router['id'] as String: router['name'] as String,
        }),
    ],
  );
}

class OwnerReportExport {
  const OwnerReportExport({
    required this.exportId,
    required this.status,
    required this.format,
    this.downloadPath,
    this.errorCode,
  });

  final String exportId;
  final String status;
  final String format;
  final String? downloadPath;
  final String? errorCode;
}

abstract interface class ReportRepository {
  Future<ReportFilters> fetchReportFilters();
  Future<OwnerReportExport> createGuestSalesExport({
    String period = 'this_month',
    String? from,
    String? to,
    required String format,
    String? siteId,
    String? routerId,
    required String idempotencyKey,
  });
  Future<OwnerReportExport> fetchReportExport(String exportId);
  Future<Uint8List> downloadReportExport(OwnerReportExport export);
}

class AgentOptions {
  AgentOptions(this.sites, this.batches);

  final Map<String, String> sites;
  final Map<String, AgentBatch> batches;

  bool uniqueLabel(AgentBatch batch) => _labelCounts[(batch.siteId, batch.name)] == 1;

  late final Map<(String, String?), int> _labelCounts = _countLabels();

  Map<(String, String?), int> _countLabels() {
    final counts = <(String, String?), int>{};
    for (final batch in batches.values) {
      counts.update((batch.siteId, batch.name), (n) => n + 1, ifAbsent: () => 1);
    }
    return counts;
  }
}

class AgentBatch {
  const AgentBatch(this.siteId, this.name, this.seconds, this.status);

  final String siteId;
  final String? name;
  final int? seconds;
  final String status;
}

class OwnerAgent {
  const OwnerAgent({
    required this.agentId,
    required this.name,
    required this.status,
    required this.siteIds,
    this.email,
    this.invitationStatus,
    this.invitationId,
    this.invitationExpiresAt,
    this.canManage = true,
    this.voucherBatchIds = const [],
  });
  final String agentId;
  final String name;
  final String status;
  final String? email;
  final String? invitationStatus;
  final String? invitationId;
  final DateTime? invitationExpiresAt;
  final bool canManage;
  bool get invited => invitationStatus == 'PENDING_ACCEPTANCE' || invitationStatus == 'EXPIRED';
  bool get active => !invited && status == 'ACTIVE';
  final List<String> siteIds;
  final List<String> voucherBatchIds;
}

abstract interface class AgentRepository {
  Future<AgentOptions> fetchAgentOptions();
  Future<List<OwnerAgent>> fetchAgents();
  Future<OwnerAgent> fetchAgent(String agentId);
  Future<OwnerAgent> createAgent({
    required String name,
    required String email,
    required List<String> siteIds,
    required List<String> voucherBatchIds,
    required String idempotencyKey,
  });
  Future<OwnerAgent> resendAgentInvitation({
    required String agentId,
    required String invitationId,
    required String idempotencyKey,
  });
  Future<OwnerAgent> updateAgentAssignments({
    required String agentId,
    required List<String> siteIds,
  });
  Future<OwnerAgent> updateAgent({
    required String agentId,
    List<String>? siteIds,
    List<String>? voucherBatchIds,
    String? status,
  });
}

abstract interface class OwnerSettingsRepository {
  Future<List<Map<String, Object?>>> fetchRoles();
  Future<List<Map<String, Object?>>> fetchMembers();
  Future<Map<String, Object?>> updateMember({
    required String memberId,
    required List<String> roles,
    List<String>? expectedRoles,
    String? expectedStatus,
    String? status,
  });
  Future<Map<String, Object?>> inviteMember({
    required String idempotencyKey,
    required String email,
    required List<String> roles,
  });
  Future<List<Map<String, Object?>>> fetchAuditEvents({String? period});
  Future<List<Map<String, Object?>>> fetchTemplates();
  Future<Map<String, Object?>> createTemplate({
    required String idempotencyKey,
    required Map<String, Object?> body,
  });
  Future<Map<String, Object?>> updateTemplate({
    required String templateId,
    required Map<String, Object?> body,
  });
  Future<Map<String, Object?>> previewTemplate({
    required String templateId,
    required Map<String, String> variables,
  });
  Future<Map<String, Object?>> publishTemplate({
    required String templateId,
    required String draftVersionId,
    required String idempotencyKey,
  });
  Future<List<Map<String, Object?>>> fetchTemplateVersions(String templateId);
  Future<List<Map<String, Object?>>> fetchIntegrationActivity({
    required String recordType,
    required String recordId,
  });
  Future<List<Map<String, Object?>>> fetchIntegrations();
  Future<Map<String, Object?>> fetchIntegrationStatus();
  Future<Uint8List> fetchBrandingLogo(String siteId, String assetId);
  Future<Map<String, Object?>> fetchBranding(String siteId);
  Future<Map<String, Object?>> uploadBrandingAsset({
    required String siteId,
    required String filename,
    required Uint8List bytes,
  });
  Future<Map<String, Object?>> updateBranding({
    required String siteId,
    required Map<String, Object?> body,
  });
  Future<Map<String, Object?>> publishBranding({
    required String siteId,
    required int draftVersion,
    required String idempotencyKey,
  });
  Future<Map<String, Object?>> previewGuestPortal({
    required String siteId,
    required String locale,
    required String version,
  });
}

class RouterVerification {
  const RouterVerification({
    required this.verificationId,
    required this.status,
    required this.safeSummary,
    this.kind,
  });

  final String verificationId;
  final String status;
  final String safeSummary;
  final String? kind;
}

sealed class SignInResult {
  const SignInResult();
}

final class SignedIn extends SignInResult {
  const SignedIn(this.profile);

  final OwnerProfile profile;
}

class SignInChallenge extends SignInResult {
  const SignInChallenge({
    required this.maskedEmail,
    required this.challengeId,
    this.resendAfterSeconds = 0,
    this.expiresAt,
  });

  final String maskedEmail;
  final String challengeId;
  final int resendAfterSeconds;
  final DateTime? expiresAt;
}

class BusinessRegistrationResult {
  const BusinessRegistrationResult({
    required this.registrationId,
    required this.ownerId,
    required this.businessName,
    required this.email,
    required this.invoiceId,
    required this.priceAmount,
    required this.currency,
  });

  final String registrationId;
  final String ownerId;
  final String businessName;
  final String email;
  final String invoiceId;
  final int priceAmount;
  final String currency;
}

class SubscriptionSnapshot {
  const SubscriptionSnapshot({
    required this.status,
    required this.priceAmount,
    required this.currency,
    required this.billingInterval,
    required this.validUntil,
    this.currentInvoiceId,
  });

  final String status;
  final int priceAmount;
  final String currency;
  final String billingInterval;
  final DateTime? validUntil;
  final String? currentInvoiceId;
}

class OwnerInvoice {
  const OwnerInvoice({
    required this.invoiceId,
    required this.amount,
    required this.currency,
    required this.status,
    this.issuedAt,
  });

  final String invoiceId;
  final int amount;
  final String currency;
  final String status;
  final DateTime? issuedAt;
}

class RenewalPreview {
  const RenewalPreview({
    required this.invoiceId,
    required this.amount,
    required this.currency,
    required this.invoiceStatus,
    required this.entitlementStatus,
    required this.provider,
    required this.paymentMethod,
    this.phone,
    this.pendingRenewalId,
    this.billingInterval,
  });

  final String invoiceId;
  final int amount;
  final String currency;
  final String invoiceStatus;
  final String entitlementStatus;
  final String provider;
  final String paymentMethod;
  final String? phone;
  final String? pendingRenewalId;
  final String? billingInterval;
}

class RenewalStatus {
  const RenewalStatus({
    required this.renewalId,
    required this.invoiceId,
    required this.paymentStatus,
    required this.entitlementStatus,
    this.providerOrderId,
    this.providerStatus,
    this.failureReason,
    this.validUntil,
  });

  final String renewalId;
  final String invoiceId;
  final String paymentStatus;
  final String entitlementStatus;
  final String? providerOrderId;
  final String? providerStatus;
  final String? failureReason;
  final DateTime? validUntil;

  bool get activated =>
      paymentStatus == 'CONFIRMED' && entitlementStatus == 'ACTIVE';
  bool get resolved => activated || paymentStatus == 'FAILED';
}

abstract interface class SubscriptionRepository {
  Future<SubscriptionSnapshot> fetchSubscription();
  Future<List<OwnerInvoice>> fetchInvoices();
  Future<RenewalPreview> fetchRenewalPreview();
  Future<RenewalStatus> requestRenewal({
    required String invoiceId,
    required String phone,
    required String idempotencyKey,
  });
  Future<RenewalStatus> fetchRenewalStatus(String renewalId);
}

abstract interface class AuthRepository {
  Future<BusinessRegistrationResult> registerBusiness({
    required String businessName,
    required String ownerName,
    required String email,
    required String password,
    required String countryCode,
    required String timeZone,
    required String idempotencyKey,
  });

  Future<void> requestPasswordRecovery({required String email});

  Future<void> completePasswordRecovery({
    required String token,
    required String newPassword,
    required String confirmation,
  });

  Future<void> acceptInvitation({required String token, String? newPassword});

  Future<SignInResult> startSignIn({
    required String email,
    required String password,
    String? ownerId,
  });

  Future<OwnerProfile> verifyEmailCode({
    required SignInChallenge challenge,
    required String code,
  });

  Future<SignInChallenge> resendEmailCode(SignInChallenge challenge) async =>
      throw const OwnerRepositoryException('resendUnavailable');

  Future<OwnerProfile?> restoreSession() async => null;

  Future<void> signOut() async {}
}

abstract interface class DashboardRepository {
  Future<DashboardSnapshot> fetchDashboard(OwnerProfile owner);
  Future<List<OwnerSession>> fetchSessionPreview();
  Future<List<OwnerSession>> fetchActiveSessions({String? siteId});
  Future<OwnerSession> fetchSessionDetail(String sessionId);
}

class OwnerSession {
  const OwnerSession({
    required this.sessionId,
    required this.siteId,
    required this.status,
    required this.paymentMethod,
    required this.startedAt,
    required this.expiresAt,
    required this.remainingSeconds,
    this.passName,
    this.durationSeconds,
    this.routerId,
    this.bytesIn,
    this.bytesOut,
  });

  final String? routerId;
  final int? bytesIn;
  final int? bytesOut;
  final String sessionId;
  final String siteId;
  final String status;
  final String paymentMethod;
  final DateTime? startedAt;
  final DateTime? expiresAt;
  final int remainingSeconds;
  final String? passName;
  final int? durationSeconds;
}

/// Development fixtures shaped around the proposed owner API handoff.
/// This repository is injected explicitly by the app entry point.
class FixtureOwnerRepository
    implements
        AuthRepository,
        DashboardRepository,
        SubscriptionRepository,
        RouterActionRepository,
        SiteRepository,
        RouterSetupRepository,
        WifiPlanRepository,
        VoucherRepository,
        SalesRepository,
        ReportRepository,
        AgentRepository,
        OwnerSettingsRepository,
        BandwidthRepository {
  const FixtureOwnerRepository({
    this.subscriptionStatus = 'ACTIVE',
    this.setupComplete = true,
    this.voucherBatchStatus = 'READY',
  });

  final String subscriptionStatus;
  final bool setupComplete;
  final String voucherBatchStatus;
  static final Map<String, OwnerWifiPlan> _createdPlans = {};
  static final Map<String, OwnerWifiPlan> _createdPlansByKey = {};

  static void resetCreatedPlansForVisualTests() {
    _createdPlans.clear();
    _createdPlansByKey.clear();
  }

  @override
  Future<List<OwnerBandwidthProfile>> fetchBandwidthProfiles() async => const [
    OwnerBandwidthProfile(
      profileId: 'fixture-bandwidth-001',
      name: 'Standard',
      downloadKbps: 10000,
      uploadKbps: 5000,
      status: 'ACTIVE',
    ),
  ];
  @override
  Future<OwnerBandwidthProfile> createBandwidthProfile({
    required String name,
    required int downloadKbps,
    required int uploadKbps,
    required String idempotencyKey,
  }) async => OwnerBandwidthProfile(
    profileId: 'fixture-bandwidth-created',
    name: name,
    downloadKbps: downloadKbps,
    uploadKbps: uploadKbps,
    status: 'ACTIVE',
  );
  @override
  Future<OwnerBandwidthProfile> updateBandwidthProfile({
    required String profileId,
    String? name,
    int? downloadKbps,
    int? uploadKbps,
  }) async => OwnerBandwidthProfile(
    profileId: profileId,
    name: name ?? 'Standard',
    downloadKbps: downloadKbps ?? 10000,
    uploadKbps: uploadKbps ?? 5000,
    status: 'ACTIVE',
  );
  @override
  Future<Map<String, Object?>> previewBandwidthApplication({
    required String planId,
    required String profileId,
  }) async => {
    'preview_id': 'fixture-bandwidth-preview',
    'plan_id': planId,
    'bandwidth_profile_id': profileId,
    'eligible_router_ids': const ['fixture-router-01'],
    'conflicts': const [],
    'expires_at': '2026-12-21T12:10:00Z',
  };
  @override
  Future<List<Map<String, Object?>>> fetchBandwidthApplicationHistory(
    String planId,
  ) async => const [
    {
      'application_id': 'fixture-bandwidth-previous',
      'status': 'CONFIRMED',
      'completed_at': '2026-12-20T09:20:00+03:00',
      'router_name': 'Router 01',
      'is_previous': true,
    },
  ];

  static const _fixtureAgents = [
    OwnerAgent(
      agentId: 'fixture-agent-001',
      name: 'Agent 01',
      status: 'ACTIVE',
      email: 'agent@example.test',
      invitationStatus: 'ACCEPTED',
      siteIds: ['fixture-site-mikocheni'],
      voucherBatchIds: ['fixture-batch-001'],
    ),
  ];

  @override
  Future<List<Map<String, Object?>>> fetchRoles() async => const [
    {
      'code': 'ACCOUNT_OWNER',
      'label': 'Account Owner',
      'permissions': ['*'],
    },
    {
      'code': 'NETWORK_OPERATOR',
      'label': 'Network Operator',
      'permissions': ['routers.read'],
    },
    {
      'code': 'SALES_AGENT',
      'label': 'Sales/Agent',
      'permissions': ['sales.read'],
    },
  ];
  @override
  Future<List<Map<String, Object?>>> fetchMembers() async => const [
    {
      'member_id': 'fixture-member-001',
      'email': 'staff@example.test',
      'roles': ['NETWORK_OPERATOR', 'SALES_AGENT'],
      'status': 'ACTIVE',
    },
  ];
  @override
  Future<Map<String, Object?>> updateMember({
    required String memberId,
    required List<String> roles,
    List<String>? expectedRoles,
    String? expectedStatus,
    String? status,
  }) async => {'member_id': memberId, 'roles': roles, 'status': status ?? expectedStatus ?? 'ACTIVE'};
  @override
  Future<Map<String, Object?>> inviteMember({
    required String idempotencyKey,
    required String email,
    required List<String> roles,
  }) async => {
    'member_id': 'fixture-member-invited',
    'email': email,
    'roles': roles,
    'status': 'INVITED',
  };
  @override
  Future<List<Map<String, Object?>>> fetchAuditEvents({String? period}) async => const [
    {
      'event_id': 'fixture-audit-001',
      'actor_id': 'fixture-member-001',
      'action': 'Guest Wi-Fi paused',
      'record_type': 'router',
      'record_id': 'fixture-router-01',
      'occurred_at': '2026-12-20T09:03:00Z',
      'safe_before': {'status': 'ACTIVE'},
      'safe_after': {'status': 'PAUSED'},
    },
  ];
  @override
  Future<List<Map<String, Object?>>> fetchTemplates() async => const [
    {
      'template_id': 'fixture-template-001',
      'channel': 'SMS',
      'name': 'Pass receipt',
      'subject': null,
      'body': 'Thanks for choosing {{business_name}}. Your pass lasts {{pass_duration}}.',
      'allowed_variables': ['business_name', 'pass_duration'],
      'draft_version_id': 'fixture-template-version-003',
      'published_version_number': 2,
    },
  ];
  @override
  Future<Map<String, Object?>> createTemplate({
    required String idempotencyKey,
    required Map<String, Object?> body,
  }) async => {
    ...body,
    'template_id': 'fixture-template-new',
    'draft_version_id': 'fixture-template-version-003',
    'allowed_variables': <String>[],
  };
  @override
  Future<Map<String, Object?>> updateTemplate({
    required String templateId,
    required Map<String, Object?> body,
  }) async => {
    'template_id': templateId,
    'draft_version_id': 'fixture-template-version-003',
    'allowed_variables': ['business_name', 'pass_duration'],
    ...body,
  };
  @override
  Future<Map<String, Object?>> previewTemplate({
    required String templateId,
    required Map<String, String> variables,
  }) async => {
    'template_id': templateId,
    'version_id': 'fixture-template-version-003',
    'rendered_body': "Thanks for choosing ${variables['business_name']}. Your pass lasts ${variables['pass_duration']}.",
    'sent': false,
  };
  @override
  Future<Map<String, Object?>> publishTemplate({
    required String templateId,
    required String draftVersionId,
    required String idempotencyKey,
  }) async => {
    'template_id': templateId,
    'draft_version_id': null,
    'published_version_number': 3,
    'version_number': 3,
    'version_id': draftVersionId,
    'status': 'PUBLISHED',
  };
  @override
  Future<List<Map<String, Object?>>> fetchTemplateVersions(
    String templateId,
  ) async => const [
    {
      'version_id': 'fixture-template-version-003',
      'version_number': 3,
      'status': 'PUBLISHED',
      'body': 'Thanks for choosing {{business_name}}. Your pass lasts {{pass_duration}}.',
      'created_at': '2026-12-20T10:00:00Z',
    },
  ];
  @override
  Future<List<Map<String, Object?>>> fetchIntegrationActivity({
    required String recordType,
    required String recordId,
  }) async => const [];
  @override
  Future<List<Map<String, Object?>>> fetchIntegrations() async => const [
    {
      'integration_id': 'fixture-integration-001',
      'name': 'Reporting client',
      'status': 'ACTIVE',
      'scopes': ['sales.reports.read'],
      'credential_present': false,
    },
  ];
  @override
  Future<Map<String, Object?>> fetchIntegrationStatus() async => const {};
  @override
  Future<Uint8List> fetchBrandingLogo(String siteId, String assetId) async =>
      Uint8List(0);
  @override
  Future<Map<String, Object?>> fetchBranding(String siteId) async => {
    'site_id': siteId,
    'display_name': 'Mikocheni Wi-Fi',
    'welcome_text_en': 'Mikocheni Wi-Fi',
    'welcome_text_sw': 'Karibu kwenye Wi-Fi ya wageni',
    'primary_color': '#135EE8',
    'draft_version': 2,
    'publication_status': 'DRAFT',
  };

  @override
  Future<Map<String, Object?>> uploadBrandingAsset({
    required String siteId,
    required String filename,
    required Uint8List bytes,
  }) async => {
    'asset_id': 'fixture-branding-asset-001',
    'content_type': filename.endsWith('.webp') ? 'image/webp' : 'image/png',
    'size_bytes': bytes.length,
    'status': 'UPLOADED',
  };
  @override
  Future<Map<String, Object?>> updateBranding({
    required String siteId,
    required Map<String, Object?> body,
  }) async => {
    'site_id': siteId,
    'draft_version': 3,
    'publication_status': 'DRAFT',
    ...body,
  };
  @override
  Future<Map<String, Object?>> publishBranding({
    required String siteId,
    required int draftVersion,
    required String idempotencyKey,
  }) async => {
    'site_id': siteId,
    'publication_status': 'PUBLISHED',
    'published_version': draftVersion,
    'draft_version': null,
  };
  @override
  Future<Map<String, Object?>> previewGuestPortal({
    required String siteId,
    required String locale,
    required String version,
  }) async => {
    'site_id': siteId,
    'preview_only': true,
    'locale': locale,
    'branding': await fetchBranding(siteId),
    'packages': const [],
  };

  @override
  Future<AgentOptions> fetchAgentOptions() async => AgentOptions(
    {for (final site in await fetchSites()) site.siteId: site.name},
    {for (final b in await fetchVoucherBatches())
      b.batchId: AgentBatch(b.siteId, b.planName, b.durationSeconds, b.status)},
  );

  @override
  Future<List<OwnerAgent>> fetchAgents() async => _fixtureAgents;

  @override
  Future<OwnerAgent> fetchAgent(String agentId) async => _fixtureAgents.first;

  @override
  Future<OwnerAgent> createAgent({
    required String name,
    required String email,
    required List<String> siteIds,
    required List<String> voucherBatchIds,
    required String idempotencyKey,
  }) async => OwnerAgent(
    agentId: 'fixture-agent-created',
    name: name,
    status: 'INACTIVE',
    email: email,
    invitationStatus: 'PENDING_ACCEPTANCE',
    siteIds: siteIds,
    voucherBatchIds: voucherBatchIds,
  );

  @override
  Future<OwnerAgent> resendAgentInvitation({
    required String agentId,
    required String invitationId,
    required String idempotencyKey,
  }) async {
    throw const OwnerRepositoryException('invalidApiResponse');
  }

  @override
  Future<OwnerAgent> updateAgentAssignments({
    required String agentId,
    required List<String> siteIds,
  }) async => OwnerAgent(
    agentId: agentId,
    name: 'Agent 01',
    status: 'ACTIVE',
    email: 'agent@example.test',
    invitationStatus: 'ACCEPTED',
    siteIds: siteIds,
  );

  @override
  Future<OwnerAgent> updateAgent({
    required String agentId,
    List<String>? siteIds,
    List<String>? voucherBatchIds,
    String? status,
  }) async => OwnerAgent(
    agentId: agentId,
    name: 'Agent 01',
    status: status ?? 'ACTIVE',
    email: 'agent@example.test',
    invitationStatus: 'ACCEPTED',
    siteIds: siteIds ?? const ['fixture-site-mikocheni'],
    voucherBatchIds: voucherBatchIds ?? const ['fixture-batch-001'],
  );

  @override
  Future<List<OwnerGuestSale>> fetchGuestSales({String? status}) async =>
      _fixtureSales
          .where((sale) => status == null || sale.status == status)
          .toList();

  @override
  Future<OwnerSalesPage> fetchGuestSalesPage({
    String? status,
    bool refunds = false,
    bool today = false,
    required int page,
  }) async => OwnerSalesPage(
    sales: page == 1
        ? (await fetchGuestSales(status: status))
            .where((sale) => !refunds || sale.hasRefundActivity)
            .toList()
        : const [],
    hasMore: false,
  );

  @override
  Future<OwnerGuestSale> fetchGuestSale(String saleId) async =>
      _fixtureSales.firstWhere(
        (sale) => sale.saleId == saleId,
        orElse: () => throw const OwnerRepositoryException('notFound'),
      );

  @override
  Future<OwnerSalesSummary> fetchTodaySalesSummary() async =>
      const OwnerSalesSummary(confirmedAmount: 68000, settledAmount: 61000,latest:_fixtureSales);

  @override
  Future<ReportFilters> fetchReportFilters() async => ReportFilters(
    DateTime.now(),
    [
      for (final site in await fetchSites())
        ReportLocation(site.siteId, site.name, {
          for (var i = 1; i <= (site.routerCount ?? 0); i++)
            '${site.siteId}-$i': 'Router $i',
        }),
    ],
  );

  @override
  Future<OwnerReportExport> createGuestSalesExport({
    String period = 'this_month',
    String? from,
    String? to,
    required String format,
    String? siteId,
    String? routerId,
    required String idempotencyKey,
  }) async => OwnerReportExport(
    exportId: 'fixture-report-$format',
    status: 'PENDING',
    format: format,
  );

  @override
  Future<OwnerReportExport> fetchReportExport(String exportId) async =>
      OwnerReportExport(
        exportId: exportId,
        status: 'READY',
        format: exportId.endsWith('PDF')?'PDF':'CSV',
        downloadPath: '/api/v1/owner/reports/exports/$exportId/download',
      );

  @override
  Future<Uint8List> downloadReportExport(OwnerReportExport export) async =>
      Uint8List.fromList('fixture report'.codeUnits);

  static const _fixtureSales = [
    OwnerGuestSale(
      saleId: 'fixture-sale-104',
      status: 'PENDING',
      amount: 2000,
      currency: 'TZS',
      paymentMethod: 'MOBILE_MONEY',
      siteId: 'fixture-site-mikocheni',
      packageName: '12-hour pass',
      durationSeconds: 43200,
    ),
    OwnerGuestSale(
      saleId: 'fixture-sale-105',
      status: 'CONFIRMED',
      amount: 3000,
      currency: 'TZS',
      paymentMethod: 'MOBILE_MONEY',
      siteId: 'fixture-site-sinza',
      packageName: 'Day pass',
      durationSeconds: 86400,
    ),
  ];

  @override
  Future<List<OwnerSite>> fetchSites() async => const [
    OwnerSite(
      siteId: 'fixture-site-mikocheni',
      name: 'Mikocheni',
      status: 'ACTIVE',
      timeZone: 'Africa/Dar_es_Salaam',
      routerCount: 2,
      onlineRouterCount: 2,
      accessPointCount: 1,
      activeSessionCount: 32,
    ),
    OwnerSite(
      siteId: 'fixture-site-sinza',
      name: 'Sinza',
      status: 'ACTIVE',
      timeZone: 'Africa/Dar_es_Salaam',
      routerCount: 2,
      onlineRouterCount: 1,
      accessPointCount: 0,
      activeSessionCount: 14,
    ),
  ];

  @override
  Future<void> updateSite({
    required String siteId,
    required String name,
    required String timeZone,
    required String guestWifiName,
  }) async {}

  @override
  Future<OwnerSite> fetchSite(String siteId) async => OwnerSite(
    siteId: siteId,
    name: siteId.contains('sinza') ? 'Sinza' : 'Mikocheni',
    status: 'ACTIVE',
    timeZone: 'Africa/Dar_es_Salaam',
    routerCount: 2,
    onlineRouterCount: 2,
    accessPointCount: 1,
    activeSessionCount: siteId.contains('sinza') ? 14 : 32,
  );

  @override
  Future<Map<String, Object?>> fetchSiteUptime({
    required String siteId,
    required DateTime from,
    required DateTime to,
  }) async => {
    'site_id': siteId,
    'from': from.toIso8601String(),
    'to': to.toIso8601String(),
    'data': const [],
  };

  @override
  Future<List<OwnerAccessPoint>> fetchSiteAccessPoints(String siteId) async => [
    OwnerAccessPoint(
      apId: 'fixture-ap-lobby',
      name: 'Lobby access point',
      compatibility: 'SUPPORTED',
      status: 'ONLINE',
      lastSeenAt: DateTime.now().subtract(const Duration(minutes: 1)),
    ),
    OwnerAccessPoint(
      apId: 'fixture-ap-office',
      name: 'Office access point',
      compatibility: 'UNSUPPORTED',
      status: 'UNKNOWN',
    ),
  ];

  @override
  Future<OwnerAccessPoint> fetchAccessPoint({
    required String siteId,
    required String apId,
  }) async =>
      (await fetchSiteAccessPoints(siteId)).firstWhere((ap) => ap.apId == apId);

  @override
  Future<OwnerAccessPoint> registerAccessPoint({
    required String siteId,
    required String name,
    required String deviceType,
    required String idempotencyKey,
  }) async => OwnerAccessPoint(
    apId: 'fixture-ap-${name.toLowerCase().replaceAll(' ', '-')}',
    name: name,
    deviceType: deviceType,
    compatibility: 'UNKNOWN',
    status: 'UNKNOWN',
  );

  @override
  Future<OwnerSite> createSite({
    required String name,
    required String timeZone,
    String? guestWifiName,
    String? address,
    required String idempotencyKey,
  }) async => OwnerSite(
    siteId: 'fixture-site-${name.toLowerCase()}',
    name: name,
    status: 'ACTIVE',
    timeZone: timeZone,
    guestWifiName: guestWifiName,
    routerCount: 0,
    onlineRouterCount: 0,
    accessPointCount: 0,
  );

  @override
  Future<OwnerRouter> fetchRouter(String routerId) async => OwnerRouter(
    routerId: routerId,
    siteId: 'fixture-site-mikocheni',
    displayName: 'Router 01',
    status: 'REACHABLE',
    guestReadiness: 'READY',
    lastSeenAt: DateTime.now(),
  );

  @override
  Future<List<RouterVerification>> fetchCurrentVerifications(
    String routerId,
  ) async => const [];

  @override
  Future<OwnerRouter> registerRouter({
    required String siteId,
    required String displayName,
    required String model,
    String? serialNumber,
    required String idempotencyKey,
  }) async => OwnerRouter(
    routerId: 'fixture-router-$displayName',
    siteId: siteId,
    displayName: displayName,
    status: 'UNVERIFIED',
  );

  @override
  Future<RouterConnection> fetchRouterConnection(String routerId) async =>
      RouterConnection(routerId: routerId, configured: false);

  @override
  Future<RouterOnboarding> fetchRouterOnboarding(String routerId) async =>
      RouterOnboarding(
        routerId: routerId,
        status: 'NOT_STARTED',
        connectionConfigured: false,
      );

  @override
  Future<RouterOnboarding> startRouterOnboarding(String routerId, {bool allowRestart = false}) async =>
      RouterOnboarding(
        routerId: routerId,
        status: 'PENDING',
        connectionConfigured: false,
        command: '/tool fetch ...',
      );

  @override
  Future<RouterConnection> configureRouterConnection({
    required String routerId,
    required String managementIp,
    required String username,
    required String password,
    required String serialNumber,
    String? wireguardPublicKey,
  }) async => RouterConnection(
    routerId: routerId,
    configured: true,
    managementIp: managementIp,
    username: username,
    serialNumber: serialNumber,
    wireguardPublicKey: wireguardPublicKey,
  );

  @override
  Future<RouterVerification> requestPrivateReachability({
    required String routerId,
    required String idempotencyKey,
  }) => requestVerification(
    routerId: routerId,
    kind: 'private-reachability',
    idempotencyKey: idempotencyKey,
  );

  @override
  Future<RouterVerification> requestVerification({
    required String routerId,
    required String kind,
    required String idempotencyKey,
  }) async => const RouterVerification(
    verificationId: 'fixture-verification-01',
    status: 'PENDING',
    safeSummary: 'Waiting for the router response.',
  );

  @override
  Future<RouterVerification> fetchVerification({
    required String routerId,
    required String verificationId,
  }) async => const RouterVerification(
    verificationId: 'fixture-verification-01',
    status: 'PENDING',
    safeSummary: 'Waiting for the router response.',
  );

  @override
  Future<List<OwnerWifiPlan>> fetchPlans() async => [
    OwnerWifiPlan(
      planId: 'fixture-plan-12h',
      siteId: 'fixture-site-mikocheni',
      name: '12-hour pass',
      priceAmount: 2000,
      currency: 'TZS',
      durationSeconds: 43200,
      enabled: true,
      siteName: 'Mikocheni',
      bandwidthProfileId: 'fixture-bandwidth-001',
      bandwidthProfileName: 'Standard',
      accessChannel: 'VOUCHER_ONLY',
    ),
    OwnerWifiPlan(
      planId: 'fixture-plan-24h',
      siteId: 'fixture-site-mikocheni',
      name: '24-hour pass',
      priceAmount: 3000,
      currency: 'TZS',
      durationSeconds: 86400,
      enabled: true,
      siteName: 'Mikocheni',
      bandwidthProfileId: 'fixture-bandwidth-001',
      bandwidthProfileName: 'Standard',
    ),
    ..._createdPlans.values,
  ];

  @override
  Future<OwnerWifiPlan> fetchPlan(String planId) async =>
      _createdPlans[planId] ??
      OwnerWifiPlan(
        planId: planId,
        siteId: 'fixture-site-mikocheni',
        name: planId.endsWith('24h') ? '24-hour pass' : '12-hour pass',
        priceAmount: planId.endsWith('24h') ? 3000 : 2000,
        currency: 'TZS',
        durationSeconds: planId.endsWith('24h') ? 86400 : 43200,
        enabled: true,
        siteName: 'Mikocheni',
        bandwidthProfileId: 'fixture-bandwidth-001',
        bandwidthProfileName: 'Standard',
        accessChannel: planId.endsWith('24h') ? 'BOTH' : 'VOUCHER_ONLY',
        detailTitle: planId.endsWith('24h')
            ? '24-hour Wi-Fi pass'
            : '12-hour Wi-Fi pass',
      );

  @override
  Future<OwnerWifiPlan> createPlan({
    required String siteId,
    required String name,
    required int priceAmount,
    required int durationSeconds,
    required bool enabled,
    required String idempotencyKey,
  }) async {
    final existing = _createdPlansByKey[idempotencyKey];
    if (existing != null) return existing;
    final plan = OwnerWifiPlan(
      planId: 'fixture-plan-created-${DateTime.now().microsecondsSinceEpoch}',
      siteId: siteId,
      name: name,
      priceAmount: priceAmount,
      currency: 'TZS',
      durationSeconds: durationSeconds,
      enabled: enabled,
      siteName: siteId.contains('sinza') ? 'Sinza' : 'Mikocheni',
    );
    _createdPlans[plan.planId] = plan;
    _createdPlansByKey[idempotencyKey] = plan;
    return plan;
  }

  @override
  Future<List<OwnerVoucherBatch>> fetchVoucherBatches() async => [
    OwnerVoucherBatch(
      batchId: 'fixture-batch-001',
      siteId: 'fixture-site-mikocheni',
      planId: 'fixture-plan-12h',
      status: voucherBatchStatus,
      voucherCount: voucherBatchStatus == 'READY' ? 100 : 0,
      requestedQuantity: 100,
      redeemedCount: voucherBatchStatus == 'READY' ? 31 : 0,
      unusedCount: voucherBatchStatus == 'READY' ? 69 : 0,
      revokedCount: 0,
    ),
  ];

  @override
  Future<OwnerVoucherBatch> fetchVoucherBatch(String batchId) async =>
      (await fetchVoucherBatches()).first;

  @override
  Future<List<Map<String, String>>> fetchIssuedVoucherCodes(
    String batchId,
  ) async => List.generate(
    100,
    (index) => {
      'voucher_id': 'fixture-voucher-$index',
      'code': 'FIXTURE-${index + 1}',
      'qr_payload': 'FIXTURE-${index + 1}',
    },
  );

  @override
  Future<OwnerVoucherExport> createPdfExport({
    required String batchId,
    required String idempotencyKey,
  }) async => OwnerVoucherExport(
    exportId: 'fixture-export-001',
    batchId: batchId,
    status: 'READY',
    downloadPath:
        '/api/v1/owner/voucher-batches/$batchId/exports/fixture-export-001/download',
  );

  @override
  Future<OwnerVoucherExport> fetchPdfExportStatus({
    required String batchId,
    required String exportId,
  }) async => OwnerVoucherExport(
    exportId: exportId,
    batchId: batchId,
    status: 'READY',
    downloadPath:
        '/api/v1/owner/voucher-batches/$batchId/exports/$exportId/download',
  );

  @override
  Future<Uint8List> downloadPdfExport({
    required String batchId,
    required String exportId,
  }) async => Uint8List.fromList('%PDF-1.4 fixture'.codeUnits);

  @override
  Future<OwnerVoucherRevocation> requestUnusedRevocation({
    required String batchId,
    required String idempotencyKey,
  }) async => OwnerVoucherRevocation(
    revocationId: 'fixture-revocation-001',
    batchId: batchId,
    status: 'PENDING',
    requestedCount: 69,
    revokedCount: 0,
  );

  @override
  Future<OwnerVoucherRevocation> fetchRevocationStatus({
    required String batchId,
    required String revocationId,
  }) async => OwnerVoucherRevocation(
    revocationId: revocationId,
    batchId: batchId,
    status: 'PENDING',
    requestedCount: 69,
    revokedCount: 0,
  );

  @override
  Future<List<RouterActionSnapshot>> fetchRouterActionHistory({
    required String routerId,
  }) async => const [
    RouterActionSnapshot(
      requestId: 'DEMO-ACT-043',
      action: 'REBOOT',
      status: 'CONFIRMED',
      safeSummary: 'Router confirmed recovery.',
      requestedAt: '10:11 EAT',
    ),
    RouterActionSnapshot(
      requestId: 'DEMO-ACT-044',
      action: 'SHUTDOWN',
      status: 'UNVERIFIED',
      safeSummary: 'Loss of contact cannot confirm shutdown.',
      requestedAt: '11:05 EAT',
    ),
  ];

  @override
  Future<RouterActionImpactPreview> fetchRouterActionImpact({
    required String routerId,
    required String action,
  }) async => RouterActionImpactPreview(
    previewId: '00000000-0000-4000-8000-000000000080',
    action: action,
    affectedActiveSessions: 32,
    managementAccessPreserved: true,
    requiresOnSiteRecovery: action == 'SHUTDOWN',
    impactCountVerified: true,
    warnings: const [],
  );

  @override
  Future<RouterActionSnapshot> requestRouterAction({
    required String routerId,
    required String action,
    required String impactPreviewId,
    required String idempotencyKey,
  }) async {
    final snapshot = RouterActionSnapshot(
      requestId: switch (action) {
        'PAUSE_GUEST_WIFI' => 'DEMO-ACT-042',
        'RESUME_GUEST_WIFI' => 'DEMO-ACT-045',
        'REBOOT' => 'DEMO-ACT-043',
        _ => idempotencyKey,
      },
      action: action,
      status: 'REQUESTED',
      safeSummary: 'Action request recorded; awaiting router confirmation.',
    );
    return snapshot;
  }

  @override
  Future<RouterActionSnapshot> fetchRouterActionStatus({
    required String routerId,
    required String requestId,
  }) async => RouterActionSnapshot(
    requestId: requestId,
    action: switch (requestId) {
      'DEMO-ACT-042' => 'PAUSE_GUEST_WIFI',
      'DEMO-ACT-044' => 'SHUTDOWN',
      'DEMO-ACT-045' => 'RESUME_GUEST_WIFI',
      _ => 'REBOOT',
    },
    status:
        const {
          'DEMO-ACT-042',
          'DEMO-ACT-043',
          'DEMO-ACT-045',
        }.contains(requestId)
        ? 'CONFIRMED'
        : 'UNVERIFIED',
    safeSummary: requestId == 'DEMO-ACT-044'
        ? 'Loss of contact cannot confirm shutdown.'
        : 'Demonstration action.',
    requestedAt: requestId == 'DEMO-ACT-044' ? '11:05 EAT' : '10:11 EAT',
  );

  @override
  Future<SignInResult> startSignIn({
    required String email,
    required String password,
    String? ownerId,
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
      resendAfterSeconds: 0,
    );
  }

  @override
  Future<BusinessRegistrationResult> registerBusiness({
    required String businessName,
    required String ownerName,
    required String email,
    required String password,
    required String countryCode,
    required String timeZone,
    required String idempotencyKey,
  }) async => BusinessRegistrationResult(
    registrationId: 'fixture-registration-001',
    ownerId: 'fixture-owner-001',
    businessName: businessName,
    email: email,
    invoiceId: 'fixture-invoice-001',
    priceAmount: 15000,
    currency: 'TZS',
  );

  @override
  Future<void> requestPasswordRecovery({required String email}) async {}

  @override
  Future<void> completePasswordRecovery({
    required String token,
    required String newPassword,
    required String confirmation,
  }) async {
    if (token.isEmpty || newPassword != confirmation) {
      throw const OwnerRepositoryException('invalidRecoveryLink');
    }
  }

  @override
  Future<void> acceptInvitation({
    required String token,
    String? newPassword,
  }) async => throw const OwnerRepositoryException('apiNotConfigured');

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
      roles: ['ACCOUNT_OWNER'],
    );
  }

  @override
  Future<SignInChallenge> resendEmailCode(SignInChallenge challenge) async =>
      challenge;

  @override
  Future<OwnerProfile?> restoreSession() async => null;

  @override
  Future<void> signOut() async {}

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
        routerId: '00000000-0000-4000-8000-000000000050',
      ),
      updatedMinutesAgo: 2,
      subscriptionStatus: subscriptionStatus,
      siteCount: 2,
      staleRouterCount: 1,
      setupComplete: setupComplete,
    );
  }

  @override
  Future<List<OwnerSession>> fetchSessionPreview() async => [
    OwnerSession(
      sessionId: 'fixture-session-104',
      siteId: 'fixture-site-mikocheni',
      status: 'ACTIVE',
      paymentMethod: 'MOBILE_MONEY',
      startedAt: DateTime.now(),
      expiresAt: DateTime.now().add(const Duration(hours: 12)),
      remainingSeconds: 43200,
      passName: '12-hour pass',
    ),
    OwnerSession(
      sessionId: 'fixture-session-118',
      siteId: 'fixture-site-mikocheni',
      status: 'ACTIVE',
      paymentMethod: 'VOUCHER',
      startedAt: DateTime.now(),
      expiresAt: DateTime.now().add(const Duration(hours: 24)),
      remainingSeconds: 86400,
      passName: '24-hour pass',
    ),
  ];

  @override
  Future<List<OwnerSession>> fetchActiveSessions({String? siteId}) async {
    final sessions = await fetchSessionPreview();
    return siteId == null
        ? sessions
        : sessions.where((session) => session.siteId == siteId).toList();
  }

  @override
  Future<OwnerSession> fetchSessionDetail(String sessionId) async {
    final sessions = await fetchSessionPreview();
    return sessions.firstWhere((session) => session.sessionId == sessionId);
  }

  @override
  Future<SubscriptionSnapshot> fetchSubscription() async =>
      SubscriptionSnapshot(
        status: subscriptionStatus,
        priceAmount: 15000,
        currency: 'TZS',
        billingInterval: 'MONTHLY',
        validUntil: null,
        currentInvoiceId: 'fixture-invoice-025',
      );

  @override
  Future<List<OwnerInvoice>> fetchInvoices() async => const [
    OwnerInvoice(
      invoiceId: 'fixture-invoice-024',
      amount: 15000,
      currency: 'TZS',
      status: 'CONFIRMED',
    ),
    OwnerInvoice(
      invoiceId: 'fixture-invoice-025',
      amount: 15000,
      currency: 'TZS',
      status: 'PENDING',
    ),
  ];

  @override
  Future<RenewalPreview> fetchRenewalPreview() async => const RenewalPreview(
    invoiceId: 'fixture-invoice-025',
    amount: 15000,
    currency: 'TZS',
    invoiceStatus: 'PENDING',
    entitlementStatus: 'EXPIRED',
    provider: 'PALMPESA',
    paymentMethod: 'MOBILE_MONEY',
  );

  @override
  Future<RenewalStatus> requestRenewal({
    required String invoiceId,
    required String phone,
    required String idempotencyKey,
  }) async => const RenewalStatus(
    renewalId: 'fixture-renewal-001',
    invoiceId: 'fixture-invoice-025',
    paymentStatus: 'PENDING',
    entitlementStatus: 'EXPIRED',
  );

  @override
  Future<RenewalStatus> fetchRenewalStatus(String renewalId) async =>
      const RenewalStatus(
        renewalId: 'fixture-renewal-001',
        invoiceId: 'fixture-invoice-025',
        paymentStatus: 'PENDING',
        entitlementStatus: 'EXPIRED',
      );
}

/// Provider-backed production repository. It is the app entry-point source;
/// fixtures stay available only to widget tests that inject them explicitly.
class ApiOwnerRepository
    implements
        GuestSetupRepository,
        CustomerPaymentsRepository,
        VoucherIssuer,
        PlanEditor,
        AuthRepository,
        DashboardRepository,
        SubscriptionRepository,
        RouterActionRepository,
        SiteRepository,
        RouterSetupRepository,
        WifiPlanRepository,
        VoucherRepository,
        SalesRepository,
        ReportRepository,
        AgentRepository,
        OwnerSettingsRepository,
        BandwidthRepository {
  ApiOwnerRepository(this._api);

  late final schedules = ScheduleRepository(this);
  late final commissions = CommissionRepository(this);

  final OwnerApiClient _api;

  @override
  Future<CustomerPaymentSettings> customerPayments({bool? vouchers}) async =>
      CustomerPaymentSettings.fromJson(
        await voucherPreference(enabled: vouchers),
      );

  @override
  Future<CustomerPaymentSettings> changeGuestGateway({
    required GatewayAction action,
    required String? gatewayId,
    required String password,
    String? token,
    String? signingSecret,
  }) async {
    try {
      final json = await _api.postCredentials(
        '$_prefix/payment-preferences/guest-sales/gateway',
        {
          'action': action.name,
          'gateway_id': gatewayId,
          'current_password': password,
          if (action == GatewayAction.connect) ...{
            'api_token': token?.trim(),
            if (signingSecret?.trim().isNotEmpty == true)
              'signing_secret': signingSecret!.trim(),
          },
        },
      );
      final settings = CustomerPaymentSettings.fromJson(json);
      final matches = switch (action) {
        GatewayAction.connect =>
          settings.id != null && settings.id != gatewayId,
        GatewayAction.enable => settings.id == gatewayId && settings.enabled,
        GatewayAction.disable => settings.id == gatewayId && !settings.enabled,
        GatewayAction.disconnect => settings.id == null,
      };
      if (!matches) {
        throw const OwnerRepositoryException(
          'integrationsLoadFailed',
          apiCode: 'GATEWAY_CHANGED',
        );
      }
      return settings;
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<Map<String, Object?>> voucherPreference({bool? enabled}) async {
    const path = '$_prefix/payment-preferences/guest-sales';
    try {
      return enabled == null
          ? await _api.get(path)
          : await _api.patch(
              path,
              body: {
                'default_provider': 'PALMPESA',
                'payment_method': 'MOBILE_MONEY',
                'voucher_enabled': enabled,
              },
            );
    } on OwnerApiException catch (e) {
      throw _mapError(e);
    }
  }

  String _batchKey(String site, String plan, int count) =>
      'ws_batch_${site}_${plan}_$count';

  @override
  Future<OwnerVoucherBatch> issueBatch(OwnerWifiPlan plan, int quantity) async {
    if (!plan.enabled ||
        !plan.voucherIssuanceEnabled ||
        !OwnerVoucherBatch.sizes.contains(quantity)) {
      throw const OwnerRepositoryException(
        'voucherGenerationUnavailableMessage',
      );
    }
    final key = _batchKey(plan.siteId, plan.planId, quantity);
    try {
      final saved = await _api.pendingBatch(key);
      if (saved != null && saved.startsWith('batch:')) {
        final batch = await fetchVoucherBatch(saved.substring(6));
        if (batch.siteId != plan.siteId ||
            batch.planId != plan.planId ||
            batch.requestedQuantity != quantity) {
          throw const OwnerRepositoryException('invalidApiResponse');
        }
        return batch;
      }
      final random = math.Random.secure();
      final requestId =
          saved ??
          List.generate(
            24,
            (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
          ).join();
      await _api.rememberBatch(key, requestId);
      final receipt = _voucherBatch(
        await _api.post(
          '$_prefix/voucher-batches',
          headers: {'Idempotency-Key': requestId},
          body: {
            'site_id': plan.siteId,
            'plan_id': plan.planId,
            'quantity': quantity,
          },
        ),
      );
      if (receipt.siteId != plan.siteId ||
          receipt.planId != plan.planId ||
          receipt.requestedQuantity != quantity ||
          receipt.batchId.isEmpty) {
        throw const OwnerRepositoryException('invalidApiResponse');
      }
      await _api.rememberBatch(key, 'batch:${receipt.batchId}');
      return receipt;
    } on OwnerApiException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<OwnerWifiPlan> editPlan(String id, Map<String, Object?> values) async {
    try {
      return _wifiPlan(await _api.patch('$_prefix/plans/$id', body: values));
    } on OwnerApiException catch (e) {
      throw _mapError(e);
    }
  }

  static const _prefix = '/api/v1/owner';

  @override
  Future<RouterOnboarding> prepareGuestSetup(
    String routerId, {
    required bool pairing,
    bool allowRestart = false,
    String wifiMode = 'EXTERNAL',
    String? wifiSsid,
  }) async {
    try {
      final path = pairing ? 'onboarding' : 'guest-setup';
      final result = await _api.post(
        '$_prefix/routers/$routerId/$path',
        body: {
          if (pairing) 'guest_setup': true else 'confirmed': true,
          if (pairing && allowRestart) 'allow_restart': true,
          if (wifiMode != 'EXTERNAL') ...{
            'wifi_mode': wifiMode,
            'wifi_ssid': wifiSsid,
          },
        },
      );
      final receipt = _routerOnboarding(result);
      // Older APIs can ignore unknown fields. Never copy a different setup.
      if (receipt.status != 'VERIFIED' &&
          (receipt.wifiMode != wifiMode ||
              (wifiMode != 'EXTERNAL' &&
                  (receipt.routerId != routerId ||
                      wifiSsid == null ||
                      receipt.wifiSsid != wifiSsid)))) {
        throw const OwnerRepositoryException('guestWifiMismatch');
      }
      return receipt;
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<List<OwnerBandwidthProfile>> fetchBandwidthProfiles() async {
    try {
      return (await _collection('$_prefix/bandwidth-profiles'))
          .map(_bandwidthProfile)
          .toList();
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<OwnerBandwidthProfile> createBandwidthProfile({
    required String name,
    required int downloadKbps,
    required int uploadKbps,
    required String idempotencyKey,
  }) async {
    try {
      return _bandwidthProfile(
        await _api.post(
          '$_prefix/bandwidth-profiles',
          headers: {'Idempotency-Key': idempotencyKey},
          body: {
            'name': name,
            'download_kbps': downloadKbps,
            'upload_kbps': uploadKbps,
          },
        ),
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<OwnerBandwidthProfile> updateBandwidthProfile({
    required String profileId,
    String? name,
    int? downloadKbps,
    int? uploadKbps,
  }) async {
    try {
      return _bandwidthProfile(
        await _api.patch(
          '$_prefix/bandwidth-profiles/$profileId',
          body: {
            'name': ?name,
            'download_kbps': ?downloadKbps,
            'upload_kbps': ?uploadKbps,
          },
        ),
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<Map<String, Object?>> previewBandwidthApplication({
    required String planId,
    required String profileId,
  }) async {
    try {
      return await _api.get(
        '$_prefix/plans/$planId/bandwidth-applications/impact-preview',
        query: {'bandwidth_profile_id': profileId},
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<List<Map<String, Object?>>> fetchBandwidthApplicationHistory(
    String planId,
  ) async {
    try {
      return await _collection('$_prefix/plans/$planId/bandwidth-applications');
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  OwnerBandwidthProfile _bandwidthProfile(Map<String, Object?> value) =>
      OwnerBandwidthProfile(
        profileId: value['profile_id']?.toString() ?? '',
        name: value['name']?.toString() ?? '',
        downloadKbps: _integer(value['download_kbps']),
        uploadKbps: _integer(value['upload_kbps']),
        status: value['status']?.toString() ?? 'INACTIVE',
      );

  Future<List<Map<String, Object?>>> _collection(
    String path, {
    String? period,
    String? recordType,
    String? recordId,
  }) async {
    final records = <Map<String, Object?>>[];
    for (var page = 1; ; page++) {
      final result = await _api.get(
        path,
        query: {
          'page': '$page',
          'per_page': '100',
          'period': ?period,
          'record_type': ?recordType,
          'record_id': ?recordId,
        },
      );
      final data = result['data'];
      final meta = result['meta'];
      final lastPage = meta is Map ? _optionalCount(meta['last_page']) : null;
      if (data is! List || data.any((row) => row is! Map<String, Object?>) ||
          (meta != null && (meta is! Map || _optionalCount(meta['current_page']) != page ||
              lastPage == null || lastPage < page))) {
        throw const OwnerRepositoryException('invalidApiResponse');
      }
      records.addAll(data.cast<Map<String, Object?>>());
      if (lastPage != null ? page >= lastPage : data.length < 100) break;
    }
    return records;
  }

  @override
  Future<List<Map<String, Object?>>> fetchRoles() async {
    try {
      return await _collection('$_prefix/roles');
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<List<Map<String, Object?>>> fetchMembers() async {
    try {
      return await _collection('$_prefix/members');
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<Map<String, Object?>> updateMember({
    required String memberId,
    required List<String> roles,
    List<String>? expectedRoles,
    String? expectedStatus,
    String? status,
  }) async {
    try {
      return await _api.patch(
        '$_prefix/members/$memberId',
        body: {
          'roles': roles,
          'status': ?status,
          'expected_roles': ?expectedRoles,
          'expected_status': ?expectedStatus,
        },
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<Map<String, Object?>> inviteMember({
    required String idempotencyKey,
    required String email,
    required List<String> roles,
  }) async {
    try {
      return await _api.post(
        '$_prefix/members',
        headers: {'Idempotency-Key': idempotencyKey},
        body: {'email': email, 'roles': roles},
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<List<Map<String, Object?>>> fetchAuditEvents({String? period}) async {
    try {
      return await _collection('$_prefix/audit-events', period: period);
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<List<Map<String, Object?>>> fetchTemplates() async {
    try {
      return await _collection('$_prefix/message-templates');
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<Map<String, Object?>> createTemplate({
    required String idempotencyKey,
    required Map<String, Object?> body,
  }) async {
    try {
      return await _api.post(
        '$_prefix/message-templates',
        headers: {'Idempotency-Key': idempotencyKey},
        body: body,
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<Map<String, Object?>> updateTemplate({
    required String templateId,
    required Map<String, Object?> body,
  }) async {
    try {
      return await _api.patch(
        '$_prefix/message-templates/$templateId',
        body: body,
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<Map<String, Object?>> previewTemplate({
    required String templateId,
    required Map<String, String> variables,
  }) async {
    try {
      return await _api.post(
        '$_prefix/message-templates/$templateId/preview',
        body: {'variables': variables},
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<Map<String, Object?>> publishTemplate({
    required String templateId,
    required String draftVersionId,
    required String idempotencyKey,
  }) async {
    try {
      return await _api.post(
        '$_prefix/message-templates/$templateId/publish',
        headers: {'Idempotency-Key': idempotencyKey},
        body: {'version_id': draftVersionId, 'confirmed': true},
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<List<Map<String, Object?>>> fetchTemplateVersions(
    String templateId,
  ) async {
    try {
      return await _collection(
        '$_prefix/message-templates/$templateId/versions',
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<List<Map<String, Object?>>> fetchIntegrationActivity({
    required String recordType,
    required String recordId,
  }) async {
    try {
      final rows = await _collection(
        '$_prefix/audit-events',
        recordType: recordType,
        recordId: recordId,
      );
      return rows.where((row) => row['record_type'] == recordType &&
          row['record_id'] == recordId).toList();
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<List<Map<String, Object?>>> fetchIntegrations() async {
    try {
      return await _collection('$_prefix/integrations');
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<Map<String, Object?>> fetchIntegrationStatus() async {
    try {
      return await _api.get('$_prefix/integration-status');
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<Uint8List> fetchBrandingLogo(String siteId, String assetId) async {
    try {
      return await _api.getExportBytes(
        '$_prefix/sites/$siteId/branding/assets/$assetId/download',
        accept: 'image/png,image/jpeg,image/webp',
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<Map<String, Object?>> fetchBranding(String siteId) async {
    try {
      return await _api.get('$_prefix/sites/$siteId/branding');
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<Map<String, Object?>> uploadBrandingAsset({
    required String siteId,
    required String filename,
    required Uint8List bytes,
  }) async {
    try {
      return await _api.postMultipartFile(
        '$_prefix/sites/$siteId/branding/assets',
        fieldName: 'file',
        filename: filename,
        bytes: bytes,
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<Map<String, Object?>> updateBranding({
    required String siteId,
    required Map<String, Object?> body,
  }) async {
    try {
      return await _api.patch('$_prefix/sites/$siteId/branding', body: body);
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<Map<String, Object?>> publishBranding({
    required String siteId,
    required int draftVersion,
    required String idempotencyKey,
  }) async {
    try {
      return await _api.post(
        '$_prefix/sites/$siteId/branding/publish',
        headers: {'Idempotency-Key': idempotencyKey},
        body: {'draft_version': draftVersion, 'confirmed': true},
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<Map<String, Object?>> previewGuestPortal({
    required String siteId,
    required String locale,
    required String version,
  }) async {
    try {
      return await _api.get(
        '$_prefix/sites/$siteId/guest-portal/preview',
        query: {'locale': locale, 'version': version},
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<List<OwnerGuestSale>> fetchGuestSales({String? status}) async {
    return (await fetchGuestSalesPage(status: status, page: 1)).sales;
  }

  @override
  Future<OwnerSalesPage> fetchGuestSalesPage({
    String? status,
    bool refunds = false,
    bool today = false,
    required int page,
  }) async {
    try {
      final result = await _api.get(
        '$_prefix/sales',
        query: {
          'page': '$page', 'per_page': '100', 'status': ?status,
          if (today) 'period': 'today',
          if (refunds) 'refunds': '1',
        },
      );
      final data = result['data'];
      final meta = result['meta'];
      if (data is! List || meta is! Map || meta['current_page'] != page ||
          meta['last_page'] is! int || (meta['last_page'] as int) < page) {
        throw const OwnerRepositoryException('salesLoadFailed');
      }
      final lastPage = meta['last_page'] as int;
      final rows = data.map(_saleFromJson).toList();
      if (rows.any((sale) => (refunds && !sale.hasRefundActivity) ||
          (status != null && status != sale.status))) {
        throw const OwnerRepositoryException('salesLoadFailed');
      }
      return OwnerSalesPage(
        sales: rows,
        hasMore: page < lastPage,
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<OwnerGuestSale> fetchGuestSale(String saleId) async {
    try {
      final sale = _saleFromJson(await _api.get('$_prefix/sales/$saleId'));
      if (sale.saleId != saleId) {
        throw const OwnerRepositoryException('salesLoadFailed');
      }
      return sale;
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<OwnerSalesSummary> fetchTodaySalesSummary() async {
    try {
      final result=await _api.get('$_prefix/sales',query:const {'period':'today','per_page':'3'});
      final totals=result['totals'];
      final rows=result['data'];
      if(totals is! Map<String,Object?> || totals['confirmed_amount'] is! int || rows is! List){
        throw const OwnerRepositoryException('salesLoadFailed');
      }
      return OwnerSalesSummary(confirmedAmount:totals['confirmed_amount'] as int,
        settledAmount: totals['settled_amount'] as int?,
        pendingCount: _optionalCount(totals['pending_count']),
        refundCount: _optionalCount(totals['refund_count']),
        latest: rows.map(_saleFromJson).toList());
    } on OwnerApiException catch(error){throw _mapError(error);}
  }

  @override
  Future<ReportFilters> fetchReportFilters() async {
    try {
      return ReportFilters.fromJson(await _api.get('$_prefix/reports/filters'));
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<OwnerReportExport> createGuestSalesExport({
    String period = 'this_month',
    String? from,
    String? to,
    required String format,
    String? siteId,
    String? routerId,
    required String idempotencyKey,
  }) async {
    try {
      return _reportExport(
        await _api.post(
          '$_prefix/reports/exports',
          headers: {'Idempotency-Key': idempotencyKey},
          body: {
            'report_type': 'GUEST_SALES',
            'site_id': siteId,
            'router_id': ?routerId,
            if (from == null && to == null)
              'period': period
            else ...{
              'from': from,
              'to': to,
            },
            'format': format,
          },
        ),
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<OwnerReportExport> fetchReportExport(String exportId) async {
    try {
      final result = _reportExport(
        await _api.get('$_prefix/reports/exports/$exportId'),
      );
      if (result.exportId != exportId) {
        throw const OwnerRepositoryException('reportRequestFailed');
      }
      return result;
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<Uint8List> downloadReportExport(OwnerReportExport export) async {
    final expectedPath = '$_prefix/reports/exports/${export.exportId}/download';
    if (export.status != 'READY' || export.downloadPath != expectedPath) {
      throw const OwnerRepositoryException('reportExportNotReady');
    }
    try {
      return await _api.getExportBytes(
        expectedPath,
        accept: export.format == 'CSV' ? 'text/csv' : 'application/pdf',
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  OwnerReportExport _reportExport(Map<String, Object?> value) =>
      OwnerReportExport(
        exportId: value['export_id']?.toString() ?? '',
        status: value['status']?.toString() ?? 'FAILED',
        format: value['format']?.toString() ?? '',
        downloadPath: value['download_path']?.toString(),
        errorCode: value['error_code']?.toString(),
      );

  @override
  Future<AgentOptions> fetchAgentOptions() async {
    final sites = <String, String>{};
    final batches = <String, AgentBatch>{};
    await for (final page in _agentPages('/assignment-options')) {
      for (final site in _agentRows(page['sites'])) {
        sites[_agentString(site['id'])] = _agentString(site['name']);
      }
      for (final batch in _agentRows(page['batches'])) {
        batches[_agentString(batch['batch_id'])] = AgentBatch(
          _agentString(batch['site_id']),
          batch['name']?.toString(),
          _optionalCount(batch['duration_seconds']),
          _agentString(batch['status']),
        );
      }
    }
    return AgentOptions(sites, batches);
  }

  Stream<Map<String, Object?>> _agentPages(String suffix) async* {
    try {
      for (var page = 1; ; page++) {
        final result = await _api.get(
          '$_prefix/agents$suffix',
          query: {'page': '$page', 'per_page': '100'},
        );
        final meta = result['meta'];
        if (meta is! Map || _optionalCount(meta['current_page']) != page ||
            (_optionalCount(meta['last_page']) ?? 0) < page) {
          throw const OwnerRepositoryException('invalidApiResponse');
        }
        yield result;
        if (page == _optionalCount(meta['last_page'])) break;
      }
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  Iterable<Map<String, Object?>> _agentRows(Object? rows) sync* {
    if (rows is! List) throw const OwnerRepositoryException('invalidApiResponse');
    for (final row in rows) {
      if (row is! Map<String, Object?>) throw const OwnerRepositoryException('invalidApiResponse');
      yield row;
    }
  }

  String _agentString(Object? value) {
    if (value is! String || value.trim().isEmpty) {
      throw const OwnerRepositoryException('invalidApiResponse');
    }
    return value;
  }

  @override
  Future<List<OwnerAgent>> fetchAgents() async {
    final agents = <String, OwnerAgent>{};
    await for (final page in _agentPages('')) {
      for (final row in _agentRows(page['data'])) {
        final agent = _agent(row);
        agents[agent.agentId] = agent;
      }
    }
    return agents.values.toList();
  }

  @override
  Future<OwnerAgent> fetchAgent(String agentId) async {
    try {
      return _agent(await _api.get('$_prefix/agents/$agentId'), expected: agentId);
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<OwnerAgent> createAgent({
    required String name,
    required String email,
    required List<String> siteIds,
    required List<String> voucherBatchIds,
    required String idempotencyKey,
  }) async {
    try {
      return _agent(
        await _api.post(
          '$_prefix/agents',
          headers: {'Idempotency-Key': idempotencyKey},
          body: {
            'name': name,
            'email': email,
            'site_ids': siteIds,
            'voucher_batch_ids': voucherBatchIds,
          },
        ),
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<OwnerAgent> resendAgentInvitation({
    required String agentId,
    required String invitationId,
    required String idempotencyKey,
  }) async {
    try {
      final result = _agent(
        await _api.post(
          '$_prefix/agents/$agentId/invitations',
          headers: {'Idempotency-Key': idempotencyKey},
          body: {'invitation_id': invitationId},
        ),
        expected: agentId,
      );
      if (result.status != 'INACTIVE' ||
          result.invitationStatus != 'PENDING_ACCEPTANCE' ||
          result.invitationId == null ||
          result.invitationId == invitationId ||
          result.invitationExpiresAt == null ||
          !result.invitationExpiresAt!.isAfter(DateTime.now())) {
        throw const OwnerRepositoryException('invalidApiResponse');
      }
      return result;
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<OwnerAgent> updateAgentAssignments({
    required String agentId,
    required List<String> siteIds,
  }) async {
    return updateAgent(agentId: agentId, siteIds: siteIds);
  }

  @override
  Future<OwnerAgent> updateAgent({
    required String agentId,
    List<String>? siteIds,
    List<String>? voucherBatchIds,
    String? status,
  }) async {
    try {
      return _agent(
        await _api.patch(
          '$_prefix/agents/$agentId',
          body: {
            'site_ids': ?siteIds,
            'voucher_batch_ids': ?voucherBatchIds,
            'status': ?status,
          },
        ),
        expected: agentId,
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  OwnerAgent _agent(Map<String, Object?> value, {String? expected}) {
    final id = _agentString(value['agent_id']);
    final status = _agentString(value['status']);
    final sites = value['site_ids'];
    final batches = value['voucher_batch_ids'];
    if ((expected != null && id != expected) ||
        !const {'ACTIVE', 'INACTIVE'}.contains(status) ||
        sites is! List || batches is! List) {
      throw const OwnerRepositoryException('invalidApiResponse');
    }
    return OwnerAgent(
      agentId: id,
      name: _agentString(value['name']),
      status: status,
      canManage: value['can_manage'] == true,
      email: value['email']?.toString(),
      invitationStatus: value['invitation_status']?.toString(),
      invitationId: value['invitation_id'] == null
          ? null
          : _agentString(value['invitation_id']),
      invitationExpiresAt: DateTime.tryParse(
        value['invitation_expires_at']?.toString() ?? '',
      ),
      siteIds: sites.map(_agentString).toList(),
      voucherBatchIds: batches.map(_agentString).toList(),
    );
  }

  // Keep the owner's wall clock when the phone is in another time zone.
  DateTime? _businessTime(Object? value){
    if(value is! String || value.length<19 || DateTime.tryParse(value)==null)return null;
    return DateTime.tryParse('${value.substring(0,19)}Z');
  }

  OwnerGuestSale _saleFromJson(Object? sale) {
    if (sale is! Map<String, Object?> ||
        sale['sale_id'] is! String || (sale['sale_id'] as String).isEmpty ||
        sale['status'] is! String || sale['amount'] is! int ||
        sale['currency'] is! String || (sale['currency'] as String).isEmpty) {
      throw const OwnerRepositoryException('salesLoadFailed');
    }
    return OwnerGuestSale(
      saleId: sale['sale_id'] as String,
      siteId: sale['site_id']?.toString(),
      status: sale['status'] as String,
      amount: sale['amount'] as int,
      currency: sale['currency'] as String,
      paymentMethod: sale['payment_method']?.toString() ?? 'UNKNOWN',
      provider: sale['provider']?.toString(),
      planId: sale['plan_id']?.toString(),
      packageName: sale['package_name']?.toString(),
      durationSeconds: (sale['duration_seconds'] as num?)?.toInt(),
      createdAt: DateTime.tryParse((sale['confirmed_at']??sale['created_at'])?.toString() ?? ''),
      siteName:sale['site_name'] as String?,
      localTime:_businessTime(sale['local_time']),
      businessDate:sale['business_date'] as String?,
      refundStatus: sale['refund_status']?.toString(),
    );
  }

  @override
  Future<List<OwnerSite>> fetchSites() async {
    try {
      final sites = <String, OwnerSite>{};
      for (var page = 1; ; page++) {
        final result = await _api.get(
          '$_prefix/sites',
          query: {'page': '$page', 'per_page': '100'},
        );
        final data = result['data'] as List<Object?>? ?? const [];
        for (final site in data.whereType<Map<String, Object?>>()) {
          final siteId = site['site_id']?.toString() ?? '';
          final name = site['name']?.toString() ?? '';
          if (siteId.isEmpty || name.isEmpty) continue;
          sites[siteId] = OwnerSite(
            siteId: siteId,
            name: name,
            guestWifiName: site['guest_wifi_name']?.toString(),
            status: site['status']?.toString() ?? 'INACTIVE',
            timeZone: site['time_zone']?.toString() ?? '',
            routerCount: _optionalCount(site['router_count']),
            onlineRouterCount: _optionalCount(site['online_router_count']),
            accessPointCount: _optionalCount(site['access_point_count']),
            activeSessionCount: _optionalCount(site['active_session_count']),
          );
        }
        final meta = result['meta'];
        final lastPage = meta is Map ? _optionalCount(meta['last_page']) : null;
        if (lastPage != null ? page >= lastPage : data.length < 100) break;
      }
      return sites.values.toList(growable: false);
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<void> updateSite({
    required String siteId,
    required String name,
    required String timeZone,
    required String guestWifiName,
  }) async {
    try {
      final result = await _api.patch(
        '$_prefix/sites/$siteId',
        body: {
          'name': name,
          'time_zone': timeZone,
          'guest_wifi_name': guestWifiName,
        },
      );
      if (result['site_id'] != siteId ||
          result['name'] != name ||
          result['time_zone'] != timeZone ||
          result['guest_wifi_name'] != guestWifiName) {
        throw const OwnerRepositoryException('invalidApiResponse');
      }
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<OwnerSite> fetchSite(String siteId) async {
    try {
      final result = await _api.get('$_prefix/sites/$siteId');
      final site = result['site'] is Map<String, Object?>
          ? result['site']! as Map<String, Object?>
          : result;
      final routerRecords = result['routers'];
      final apRecords = result['access_points'];
      if (site['site_id'] != siteId ||
          [routerRecords, apRecords]
              .whereType<List>()
              .expand((items) => items)
              .any(
                (item) =>
                    item is! Map ||
                    (item['site_id'] != null && item['site_id'] != siteId),
              )) {
        throw const OwnerRepositoryException('invalidApiResponse');
      }
      return OwnerSite(
        siteId: siteId,
        name: site['name']?.toString() ?? '',
        guestWifiName: site['guest_wifi_name']?.toString(),
        status: site['status']?.toString() ?? 'UNKNOWN',
        timeZone: site['time_zone']?.toString() ?? '',
        routerCount: _optionalCount(result['router_count']),
        onlineRouterCount: _optionalCount(result['online_router_count']),
        accessPointCount: _optionalCount(
          result['ap_count'] ?? result['access_point_count'],
        ),
        activeSessionCount: _optionalCount(result['active_session_count']),
        routers: routerRecords is List
            ? routerRecords
                  .whereType<Map<String, Object?>>()
                  .map(
                    (record) => OwnerRouter(
                      routerId: record['router_id']?.toString() ?? '',
                      siteId: record['site_id']?.toString() ?? siteId,
                      displayName: record['display_name']?.toString() ?? '',
                      model: record['model']?.toString(),
                      reporting: record['reporting'] as bool?,
                      status:
                          record['private_reachability']?.toString() ??
                          'UNKNOWN',
                      guestReadiness: record['guest_readiness']?.toString(),
                      lastSeenAt: DateTime.tryParse(
                        record['last_seen_at']?.toString() ?? '',
                      ),
                    ),
                  )
                  .where((router) => router.routerId.isNotEmpty)
                  .toList()
            : null,
        accessPoints: apRecords is List
            ? apRecords
                  .whereType<Map<String, Object?>>()
                  .map(_accessPointFromJson)
                  .where((ap) => ap.apId.isNotEmpty && ap.name.isNotEmpty)
                  .toList()
            : null,
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<Map<String, Object?>> fetchSiteUptime({
    required String siteId,
    required DateTime from,
    required DateTime to,
  }) async {
    try {
      return await _api.get(
        '$_prefix/sites/$siteId/uptime',
        query: {
          'from': from.toUtc().toIso8601String(),
          'to': to.toUtc().toIso8601String(),
        },
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<List<OwnerAccessPoint>> fetchSiteAccessPoints(String siteId) async {
    try {
      final points = <String, OwnerAccessPoint>{};
      for (var page = 1; ; page++) {
        final result = await _api.get(
          '$_prefix/sites/$siteId/aps',
          query: {'page': '$page', 'per_page': '100'},
        );
        final data = result['data'] as List<Object?>? ?? const [];
        for (final raw in data.whereType<Map<String, Object?>>()) {
          final id = raw['ap_id']?.toString() ?? '';
          final name = raw['name']?.toString() ?? '';
          if (id.isEmpty || name.isEmpty) continue;
          points[id] = _accessPointFromJson(raw);
        }
        final meta = result['meta'];
        final lastPage = meta is Map ? _optionalCount(meta['last_page']) : null;
        if (lastPage != null ? page >= lastPage : data.length < 100) break;
      }
      return points.values.toList(growable: false);
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  OwnerAccessPoint _accessPointFromJson(Map<String, Object?> raw) =>
      OwnerAccessPoint(
        apId: raw['ap_id']?.toString() ?? '',
        name: raw['name']?.toString() ?? '',
        deviceType: raw['device_type']?.toString(),
        compatibility: raw['compatibility']?.toString() ?? 'UNKNOWN',
        status: raw['status']?.toString() ?? 'UNKNOWN',
        lastSeenAt: DateTime.tryParse(raw['last_seen_at']?.toString() ?? ''),
      );

  @override
  Future<OwnerAccessPoint> fetchAccessPoint({
    required String siteId,
    required String apId,
  }) async {
    try {
      return _accessPointFromJson(
        await _api.get('$_prefix/sites/$siteId/aps/$apId'),
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<OwnerAccessPoint> registerAccessPoint({
    required String siteId,
    required String name,
    required String deviceType,
    required String idempotencyKey,
  }) async {
    try {
      final raw = await _api.post(
        '$_prefix/sites/$siteId/aps',
        headers: {'Idempotency-Key': idempotencyKey},
        body: {'name': name.trim(), 'device_type': deviceType},
      );
      final ap = _accessPointFromJson(raw);
      if (ap.apId.isEmpty || ap.name.isEmpty) {
        throw const OwnerRepositoryException('invalidApiResponse');
      }
      return ap;
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<OwnerSite> createSite({
    required String name,
    required String timeZone,
    String? guestWifiName,
    String? address,
    required String idempotencyKey,
  }) async {
    try {
      final result = await _api.post(
        '$_prefix/sites',
        headers: {'Idempotency-Key': idempotencyKey},
        body: {
          'name': name,
          'time_zone': timeZone,
          if (guestWifiName != null && guestWifiName.trim().isNotEmpty)
            'guest_wifi_name': guestWifiName.trim(),
          if (address != null && address.trim().isNotEmpty)
            'address': address.trim(),
        },
      );
      final siteId = result['site_id']?.toString() ?? '';
      if (siteId.isEmpty) {
        throw const OwnerRepositoryException('invalidApiResponse');
      }
      if (guestWifiName != null &&
          guestWifiName.trim().isNotEmpty &&
          result['guest_wifi_name']?.toString() != guestWifiName.trim()) {
        throw const OwnerRepositoryException('siteGuestWifiNotSaved');
      }
      return OwnerSite(
        siteId: siteId,
        name: result['name']?.toString() ?? name,
        guestWifiName: result['guest_wifi_name']?.toString(),
        status: result['status']?.toString() ?? 'ACTIVE',
        timeZone: result['time_zone']?.toString() ?? timeZone,
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<OwnerRouter> fetchRouter(String routerId) async {
    try {
      final result = await _api.get('$_prefix/routers/$routerId');
      return OwnerRouter(
        routerId: result['router_id']?.toString() ?? routerId,
        model: result['model']?.toString(),
        reporting: result['reporting'] as bool?,
        activeSessionCount: _optionalCount(result['active_session_count']),
        guestWifiName: result['guest_wifi_name']?.toString(),
        siteId: result['site_id']?.toString() ?? '',
        displayName: result['display_name']?.toString() ?? '',
        status: result['private_reachability']?.toString() ?? 'UNKNOWN',
        guestReadiness: result['guest_readiness']?.toString() ?? 'UNVERIFIED',
        guestSignInsPaused: result['guest_signins_paused'] as bool?,
        lastSeenAt: DateTime.tryParse(result['last_seen_at']?.toString() ?? ''),
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<OwnerRouter> registerRouter({
    required String siteId,
    required String displayName,
    required String model,
    String? serialNumber,
    required String idempotencyKey,
  }) async {
    try {
      final result = await _api.post(
        '$_prefix/sites/$siteId/routers',
        headers: {'Idempotency-Key': idempotencyKey},
        body: {
          'display_name': displayName,
          'model': model,
          if (serialNumber != null && serialNumber.trim().isNotEmpty)
            'serial_number': serialNumber.trim(),
        },
      );
      final routerId = result['router_id']?.toString() ?? '';
      if (routerId.isEmpty) {
        throw const OwnerRepositoryException('invalidApiResponse');
      }
      return OwnerRouter(
        routerId: routerId,
        siteId: siteId,
        displayName: result['display_name']?.toString() ?? displayName,
        status: result['status']?.toString() ?? 'UNVERIFIED',
      );
    } on OwnerApiException catch (error) {
      if (error.code == 'ROUTER_SERIAL_CONFLICT') {
        final existingId = error.details['router_id']?.toString();
        if (existingId != null && existingId.isNotEmpty) {
          final existing = await fetchRouter(existingId);
          return OwnerRouter(
            routerId: existing.routerId,
            siteId: existing.siteId,
            displayName: existing.displayName,
            status: existing.status,
            guestReadiness: existing.guestReadiness,
            lastSeenAt: existing.lastSeenAt,
            alreadyRegistered: true,
          );
        }
      }
      throw _mapError(error);
    }
  }

  @override
  Future<RouterConnection> fetchRouterConnection(String routerId) async {
    try {
      return _routerConnection(
        await _api.get('$_prefix/routers/$routerId/connection'),
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<List<RouterVerification>> fetchCurrentVerifications(
    String routerId,
  ) async {
    try {
      final latest = <String, RouterVerification>{};
      for (var page = 1; page <= 10 && latest.length < 3; page++) {
        final result = await _api.get(
          '$_prefix/routers/$routerId/verifications',
          query: {'current_only': '1', 'page': '$page', 'per_page': '100'},
        );
        final data = result['data'] as List<Object?>? ?? const [];
        for (final record in data.whereType<Map<String, Object?>>()) {
          final verification = _verification(record);
          final kind = verification.kind;
          if (kind != null && !latest.containsKey(kind)) {
            latest[kind] = verification;
          }
        }
        final meta = result['meta'];
        final lastPage = meta is Map ? _optionalCount(meta['last_page']) : null;
        if (lastPage != null ? page >= lastPage : data.length < 100) break;
      }
      return latest.values.toList(growable: false);
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<RouterOnboarding> fetchRouterOnboarding(String routerId) async {
    try {
      return _routerOnboarding(
        await _api.get('$_prefix/routers/$routerId/onboarding'),
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<RouterOnboarding> startRouterOnboarding(String routerId, {bool allowRestart = false}) async {
    try {
      return _routerOnboarding(
        await _api.post(
          '$_prefix/routers/$routerId/onboarding',
          body: {if (allowRestart) 'allow_restart': true},
        ),
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<RouterConnection> configureRouterConnection({
    required String routerId,
    required String managementIp,
    required String username,
    required String password,
    required String serialNumber,
    String? wireguardPublicKey,
  }) async {
    try {
      return _routerConnection(
        await _api.patch(
          '$_prefix/routers/$routerId/connection',
          body: {
            'management_ip': managementIp,
            'username': username,
            'password': password,
            'serial_number': serialNumber,
            if (wireguardPublicKey != null && wireguardPublicKey.isNotEmpty)
              'wireguard_public_key': wireguardPublicKey,
          },
        ),
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<RouterVerification> requestPrivateReachability({
    required String routerId,
    required String idempotencyKey,
  }) => requestVerification(
    routerId: routerId,
    kind: 'private-reachability',
    idempotencyKey: idempotencyKey,
  );

  @override
  Future<RouterVerification> requestVerification({
    required String routerId,
    required String kind,
    required String idempotencyKey,
  }) async {
    try {
      final result = await _api.post(
        '$_prefix/routers/$routerId/verifications/$kind',
        headers: {'Idempotency-Key': idempotencyKey},
        body: const {},
      );
      return _verification(result);
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<RouterVerification> fetchVerification({
    required String routerId,
    required String verificationId,
  }) async {
    try {
      return _verification(
        await _api.get(
          '$_prefix/routers/$routerId/verifications/$verificationId',
        ),
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<List<OwnerWifiPlan>> fetchPlans() async {
    try {
      final plans = <OwnerWifiPlan>[];
      final seen = <String>{};
      var page = 1;
      while (true) {
        final result = await _api.get(
          '$_prefix/plans',
          query: {'page': '$page', 'per_page': '100'},
        );
        final data = result['data'] as List<Object?>? ?? const [];
        for (final value in data.whereType<Map<String, Object?>>()) {
          final plan = _wifiPlan(value);
          if (plan.planId.isNotEmpty && seen.add(plan.planId)) plans.add(plan);
        }
        final meta = result['meta'];
        final lastPage = meta is Map<String, Object?>
            ? _integer(meta['last_page'])
            : page;
        if (lastPage <= page) break;
        if (page >= 1000) {
          throw const OwnerRepositoryException('invalidApiResponse');
        }
        page++;
      }
      return plans;
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<OwnerWifiPlan> fetchPlan(String planId) async {
    try {
      final plan = _wifiPlan(await _api.get('$_prefix/plans/$planId'));
      if (plan.planId != planId || plan.siteId.isEmpty) {
        throw const OwnerRepositoryException('invalidApiResponse');
      }
      return plan;
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<OwnerWifiPlan> createPlan({
    required String siteId,
    required String name,
    required int priceAmount,
    required int durationSeconds,
    required bool enabled,
    required String idempotencyKey,
  }) async {
    try {
      return _wifiPlan(
        await _api.post(
          '$_prefix/plans',
          headers: {'Idempotency-Key': idempotencyKey},
          body: {
            'site_id': siteId,
            'name': name,
            'price_amount': priceAmount,
            'currency': 'TZS',
            'duration_seconds': durationSeconds,
            'enabled': enabled,
          },
        ),
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<List<OwnerVoucherBatch>> fetchVoucherBatches() async {
    try {
      final batches = <OwnerVoucherBatch>[];
      final seen = <String>{};
      for (var page = 1; ; page++) {
        final result = await _api.get(
          '$_prefix/voucher-batches',
          query: {'page': '$page', 'per_page': '100'},
        );
        final data = result['data'] as List<Object?>? ?? const [];
        for (final value in data.whereType<Map<String, Object?>>()) {
          final batch = _voucherBatch(value);
          if (batch.batchId.isNotEmpty && seen.add(batch.batchId)) {
            batches.add(batch);
          }
        }
        final meta = result['meta'];
        final lastPage = meta is Map<String, Object?>
            ? _integer(meta['last_page'])
            : page;
        if (lastPage <= page) break;
        if (page >= 1000) {
          throw const OwnerRepositoryException('invalidApiResponse');
        }
      }
      return batches;
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<OwnerVoucherBatch> fetchVoucherBatch(String batchId) async {
    try {
      final batch = _voucherBatch(
        await _api.get('$_prefix/voucher-batches/$batchId'),
      );
      if (batch.batchId != batchId) {
        throw const OwnerRepositoryException('invalidApiResponse');
      }
      final key = _batchKey(
        batch.siteId,
        batch.planId,
        batch.requestedQuantity,
      );
      if ((batch.isReady || batch.status == 'FAILED') &&
          await _api.pendingBatch(key) == 'batch:$batchId') {
        await _api.forgetBatch(key);
      }
      return batch;
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<List<Map<String, String>>> fetchIssuedVoucherCodes(
    String batchId,
  ) async {
    final batch = await fetchVoucherBatch(batchId);
    if (!batch.isReady) {
      throw OwnerRepositoryException(
        batch.status == 'FAILED' ? 'voucherBatchFailed' : 'voucherBatchPending',
        apiCode: batch.errorCode,
      );
    }
    try {
      final result = await _api.get(
        '$_prefix/voucher-batches/$batchId/preview',
      );
      if (result['batch_id'] != batchId || result['vouchers'] is! List) {
        throw const OwnerRepositoryException('invalidApiResponse');
      }
      final vouchers = result['vouchers'] as List<Object?>;
      return vouchers
          .whereType<Map<String, Object?>>()
          .map((voucher) {
            return {
              'voucher_id': voucher['voucher_id']?.toString() ?? '',
              'code': voucher['code']?.toString() ?? '',
              'qr_payload': voucher['qr_payload']?.toString() ?? '',
            };
          })
          .toList(growable: false);
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<OwnerVoucherExport> createPdfExport({
    required String batchId,
    required String idempotencyKey,
  }) async {
    try {
      return _voucherExport(
        await _api.post(
          '$_prefix/voucher-batches/$batchId/exports',
          headers: {'Idempotency-Key': idempotencyKey},
          body: const {'format': 'PDF'},
        ),
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<OwnerVoucherExport> fetchPdfExportStatus({
    required String batchId,
    required String exportId,
  }) async {
    try {
      return _voucherExport(
        await _api.get('$_prefix/voucher-batches/$batchId/exports/$exportId'),
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<Uint8List> downloadPdfExport({
    required String batchId,
    required String exportId,
  }) async {
    final export = await fetchPdfExportStatus(
      batchId: batchId,
      exportId: exportId,
    );
    final path = export.downloadPath;
    if (export.status != 'READY' ||
        path == null ||
        path !=
            '$_prefix/voucher-batches/$batchId/exports/$exportId/download') {
      throw const OwnerRepositoryException('voucherExportNotReady');
    }
    try {
      return await _api.getBytes(path);
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<OwnerVoucherRevocation> requestUnusedRevocation({
    required String batchId,
    required String idempotencyKey,
  }) async {
    try {
      return _voucherRevocation(
        await _api.post(
          '$_prefix/voucher-batches/$batchId/revocations',
          headers: {'Idempotency-Key': idempotencyKey},
          body: const {'scope': 'UNUSED', 'confirmed': true},
        ),
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<OwnerVoucherRevocation> fetchRevocationStatus({
    required String batchId,
    required String revocationId,
  }) async {
    try {
      return _voucherRevocation(
        await _api.get(
          '$_prefix/voucher-batches/$batchId/revocations/$revocationId',
        ),
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<List<RouterActionSnapshot>> fetchRouterActionHistory({
    required String routerId,
  }) async {
    try {
      final actions = <String, RouterActionSnapshot>{};
      for (var page = 1; ; page++) {
        final result = await _api.get(
          '$_prefix/routers/$routerId/actions',
          query: {'page': '$page', 'per_page': '100'},
        );
        final data = result['data'] as List<Object?>? ?? const [];
        for (final raw in data.whereType<Map<String, Object?>>()) {
          final action = _routerAction(raw);
          if (action.requestId.isNotEmpty) actions[action.requestId] = action;
        }
        final meta = result['meta'];
        final lastPage = meta is Map ? _optionalCount(meta['last_page']) : null;
        if (lastPage != null ? page >= lastPage : data.length < 100) break;
      }
      return actions.values.toList(growable: false);
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<RouterActionImpactPreview> fetchRouterActionImpact({
    required String routerId,
    required String action,
  }) async {
    try {
      final result = await _api.get(
        '$_prefix/routers/$routerId/actions/impact-preview',
        query: {'action': action},
      );
      return RouterActionImpactPreview(
        previewId: result['preview_id']?.toString() ?? '',
        action: result['action']?.toString() ?? action,
        affectedActiveSessions: _integer(result['affected_active_sessions']),
        managementAccessPreserved:
            result['management_access_preserved'] == true,
        requiresOnSiteRecovery: result['requires_on_site_recovery'] == true,
        impactCountVerified: result['impact_count_verified'] == true,
        blockedReason: result['unavailable_reason']?.toString() ??
            (result.containsKey('action_available') &&
                    result['action_available'] != true
                ? 'ROUTER_ACTIONS_DISABLED'
                : null),
        warnings: (result['warnings'] as List<Object?>? ?? const [])
            .map((warning) => warning.toString())
            .toList(growable: false),
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<RouterActionSnapshot> requestRouterAction({
    required String routerId,
    required String action,
    required String impactPreviewId,
    required String idempotencyKey,
  }) async {
    try {
      final result = await _api.post(
        '$_prefix/routers/$routerId/actions',
        headers: {'Idempotency-Key': idempotencyKey},
        body: {
          'action': action,
          'impact_preview_id': impactPreviewId,
          'confirmed': true,
        },
      );
      return _routerAction(result);
    } on OwnerApiException catch (error) {
      if (error.code == 'ROUTER_INTEGRATION_DISABLED') {
        throw OwnerRepositoryException(
          'routerControlsDisabled',
          apiCode: error.details['reason']?.toString() ?? error.code,
        );
      }
      throw _mapError(error);
    }
  }

  @override
  Future<RouterActionSnapshot> fetchRouterActionStatus({
    required String routerId,
    required String requestId,
  }) async {
    try {
      final result = await _api.get(
        '$_prefix/routers/$routerId/actions/$requestId',
      );
      return _routerAction(result);
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<SubscriptionSnapshot> fetchSubscription() async {
    try {
      final value = await _api.get('$_prefix/subscription');
      return _subscription(value);
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<List<OwnerInvoice>> fetchInvoices() async {
    try {
      final invoices = <OwnerInvoice>[];
      final ids = <String>{};
      for (var page = 1; ; page++) {
        final result = await _api.get(
          '$_prefix/subscription/invoices',
          query: {'page': '$page', 'per_page': '100'},
        );
        final data = result['data'];
        final meta = _mapOf(result['meta']);
        final last = _optionalCount(meta['last_page']) ?? 1;
        if (data is! List ||
            (data.isEmpty && page < last) ||
            (_optionalCount(meta['current_page']) ?? page) != page) {
          throw const OwnerRepositoryException('invalidApiResponse');
        }
        for (final item in data) {
          final invoice = _invoice(_mapOf(item));
          if (invoice.invoiceId.isEmpty || !ids.add(invoice.invoiceId)) {
            throw const OwnerRepositoryException('invalidApiResponse');
          }
          invoices.add(invoice);
        }
        if (page >= last) return invoices;
      }
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<RenewalPreview> fetchRenewalPreview() async {
    try {
      return _renewalPreview(
        await _api.get('$_prefix/subscription/renewal-preview'),
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<RenewalStatus> requestRenewal({
    required String invoiceId,
    required String phone,
    required String idempotencyKey,
  }) async {
    try {
      final value = await _api.post(
        '$_prefix/subscription/renewals',
        headers: {'Idempotency-Key': idempotencyKey},
        body: {
          'invoice_id': invoiceId,
          'phone': phone,
          'payment_method': 'MOBILE_MONEY',
        },
      );
      return _renewal(value);
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<RenewalStatus> fetchRenewalStatus(String renewalId) async {
    try {
      return _renewal(
        await _api.get('$_prefix/subscription/renewals/$renewalId'),
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<BusinessRegistrationResult> registerBusiness({
    required String businessName,
    required String ownerName,
    required String email,
    required String password,
    required String countryCode,
    required String timeZone,
    required String idempotencyKey,
  }) async {
    try {
      final result = await _api.post(
        '$_prefix/business-registrations',
        authenticated: false,
        headers: {'Idempotency-Key': idempotencyKey},
        body: {
          'business_name': businessName,
          'owner_name': ownerName,
          'email': email,
          'password': password,
          'country_code': countryCode,
          'time_zone': timeZone,
        },
      );
      final invoice = _mapOf(result['invoice']);
      final subscription = _mapOf(result['subscription']);
      final registrationId = result['registration_id']?.toString() ?? '';
      final ownerId = result['owner_id']?.toString() ?? '';
      final invoiceId = invoice['invoice_id']?.toString() ?? '';
      if (registrationId.isEmpty || ownerId.isEmpty || invoiceId.isEmpty) {
        throw const OwnerRepositoryException('invalidApiResponse');
      }
      return BusinessRegistrationResult(
        registrationId: registrationId,
        ownerId: ownerId,
        businessName: result['business_name']?.toString() ?? businessName,
        email: result['email']?.toString() ?? email,
        invoiceId: invoiceId,
        priceAmount: _integer(subscription['price_amount']),
        currency: subscription['currency']?.toString() ?? 'TZS',
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<void> requestPasswordRecovery({required String email}) async {
    try {
      final result = await _api.post(
        '$_prefix/auth/recovery-requests',
        authenticated: false,
        body: {'email': email},
      );
      if (result['accepted'] != true) {
        throw const OwnerRepositoryException('invalidApiResponse');
      }
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<void> completePasswordRecovery({
    required String token,
    required String newPassword,
    required String confirmation,
  }) async {
    try {
      await _api.post(
        '$_prefix/auth/recoveries/${Uri.encodeComponent(token)}/complete',
        authenticated: false,
        body: {
          'new_password': newPassword,
          'new_password_confirmation': confirmation,
        },
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<void> acceptInvitation({
    required String token,
    String? newPassword,
  }) async {
    try {
      final result = await _api.post(
        '$_prefix/invitations/accept',
        authenticated: false,
        body: {
          'token': token,
          if (newPassword != null) ...{
            'password': newPassword,
            'password_confirmation': newPassword,
          },
        },
      );
      if (result['status'] != 'ACTIVE' || result['mfa_required'] is! bool) {
        throw const OwnerRepositoryException('invalidApiResponse');
      }
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<SignInResult> startSignIn({
    required String email,
    required String password,
    String? ownerId,
  }) async {
    try {
      final result = await _api.post(
        '$_prefix/auth/sign-in',
        authenticated: false,
        body: {
          'email': email,
          'password': password,
          if (ownerId != null && ownerId.trim().isNotEmpty)
            'owner_id': ownerId.trim(),
        },
      );
      if (result.containsKey('access_token')) {
        if (result.containsKey('challenge_id') ||
            result['token_type'] != 'Bearer') {
          throw const OwnerRepositoryException('invalidApiResponse');
        }
        return SignedIn(await _startSession(result));
      }
      return _challenge(result);
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<SignInChallenge> resendEmailCode(SignInChallenge challenge) async {
    try {
      final result = await _api.post(
        '$_prefix/auth/mfa/email/resend',
        authenticated: false,
        body: {'challenge_id': challenge.challengeId},
      );
      return _challenge(result);
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<OwnerProfile> verifyEmailCode({
    required SignInChallenge challenge,
    required String code,
  }) async {
    try {
      final result = await _api.post(
        '$_prefix/auth/mfa/email/verify',
        authenticated: false,
        body: {'challenge_id': challenge.challengeId, 'code': code},
      );
      return await _startSession(result);
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  Future<OwnerProfile> _startSession(Map<String, Object?> result) async {
    final token = result['access_token'];
    if (token is! String || token.trim().isEmpty) {
      throw const OwnerRepositoryException('invalidApiResponse');
    }
    await _api.saveAccessToken(token);
    try {
      return await _getCurrentOwner();
    } catch (_) {
      await _api.clearAccessToken();
      rethrow;
    }
  }

  @override
  Future<OwnerProfile?> restoreSession() async {
    final token = await _api.readAccessToken();
    if (token == null || token.isEmpty) {
      return null;
    }
    try {
      return await _getCurrentOwner();
    } on OwnerApiException catch (error) {
      if (error.statusCode == 401) {
        await _api.clearAccessToken();
        return null;
      }
      throw _mapError(error);
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _api.post('$_prefix/auth/sign-out');
    } on OwnerApiException catch (error) {
      if (error.statusCode != 401) {
        throw _mapError(error);
      }
    } finally {
      await _api.clearAccessToken();
    }
  }

  @override
  Future<DashboardSnapshot> fetchDashboard(OwnerProfile owner) async {
    try {
      final dashboard = await _api.get('$_prefix/dashboard');
      final totals = _dashboardTotals(dashboard['today']);
      final routerSummary = _mapOf(dashboard['router_summary']);
      final subscription = _mapOf(dashboard['subscription']);
      final setupProgress = _mapOf(dashboard['setup_progress']);
      final connectedSessions = await _previewTotal(
        '$_prefix/dashboard/session-preview',
      );
      final updatedAt = DateTime.tryParse(
        routerSummary['as_of']?.toString() ?? '',
      );
      final updatedMinutesAgo = updatedAt == null
          ? 0
          : math.max(
              0,
              DateTime.now().difference(updatedAt.toLocal()).inMinutes,
            );
      return DashboardSnapshot(
        owner: owner,
        connectedSessions: connectedSessions,
        routersOnline: _integer(routerSummary['online']),
        routersTotal: _integer(routerSummary['total']),
        wifiSalesTzs: totals?.amount,
        passesIssued: totals?.passes,
        salesBySite: totals?.sites,
        salesRestricted:
            dashboard.containsKey('today') && dashboard['today'] == null,
        attentionRouter: null,
        updatedMinutesAgo: updatedMinutesAgo,
        subscriptionStatus: subscription['status']?.toString() ?? 'PENDING',
        siteCount: _integer(dashboard['site_count']),
        staleRouterCount: _integer(routerSummary['stale']),
        nextSetupStep: setupProgress['next_step'] as String?,
        setupComplete: setupProgress.isEmpty
            ? null
            : setupProgress['status'] == 'COMPLETE',
      );
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<List<OwnerSession>> fetchSessionPreview() async {
    try {
      final result = await _api.get(
        '$_prefix/dashboard/session-preview',
        query: const {'page': '1', 'per_page': '100'},
      );
      return (result['data'] as List<Object?>? ?? const [])
          .whereType<Map<String, Object?>>()
          .map(
            (session) => OwnerSession(
              routerId: session['router_id']?.toString(),
              durationSeconds: _optionalCount(session['duration_seconds']),
              bytesIn: session['bytes_in'] == null
                  ? null
                  : _integer(session['bytes_in']),
              bytesOut: session['bytes_out'] == null
                  ? null
                  : _integer(session['bytes_out']),
              sessionId: session['session_id']?.toString() ?? '',
              siteId: session['site_id']?.toString() ?? '',
              status: session['status']?.toString() ?? 'UNKNOWN',
              paymentMethod: session['payment_method']?.toString() ?? 'UNKNOWN',
              startedAt: DateTime.tryParse(
                session['started_at']?.toString() ?? '',
              ),
              expiresAt: DateTime.tryParse(
                session['expires_at']?.toString() ?? '',
              ),
              remainingSeconds: _integer(session['remaining_seconds']),
            ),
          )
          .where((session) => session.sessionId.isNotEmpty)
          .toList(growable: false);
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  OwnerSession _sessionFromJson(Map<String, Object?> session) => OwnerSession(
    routerId: session['router_id']?.toString(),
    bytesIn: session['bytes_in'] == null ? null : _integer(session['bytes_in']),
    bytesOut: session['bytes_out'] == null
        ? null
        : _integer(session['bytes_out']),
    sessionId: session['session_id']?.toString() ?? '',
    siteId: session['site_id']?.toString() ?? '',
    status: session['status']?.toString() ?? 'UNKNOWN',
    paymentMethod: session['payment_method']?.toString() ?? 'UNKNOWN',
    startedAt: DateTime.tryParse(session['started_at']?.toString() ?? ''),
    expiresAt: DateTime.tryParse(session['expires_at']?.toString() ?? ''),
    remainingSeconds: _integer(session['remaining_seconds']),
  );

  @override
  Future<List<OwnerSession>> fetchActiveSessions({String? siteId}) async {
    try {
      final sessions = <OwnerSession>[];
      var page = 1;
      while (true) {
        final result = await _api.get(
          '$_prefix/sessions',
          query: {
            'page': '$page',
            'per_page': '100',
            'status': 'ACTIVE',
            'site_id': ?siteId,
          },
        );
        sessions.addAll(
          (result['data'] as List<Object?>? ?? const [])
              .whereType<Map<String, Object?>>()
              .map(_sessionFromJson)
              .where((session) => session.sessionId.isNotEmpty),
        );
        final meta = _mapOf(result['meta']);
        final lastPage = _integer(meta['last_page']);
        if (lastPage <= page) break;
        page++;
      }
      return sessions;
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<OwnerSession> fetchSessionDetail(String sessionId) async {
    try {
      final result = await _api.get(
        '$_prefix/sessions/${Uri.encodeComponent(sessionId)}',
      );
      return _sessionFromJson(result);
    } on OwnerApiException catch (error) {
      throw _mapError(error);
    }
  }

  // Keep a missing or inconsistent summary distinct from a confirmed quiet day.
  static ({int amount, int passes, List<SiteSales> sites})? _dashboardTotals(
    Object? value,
  ) {
    if (value
        case {
          'currency': 'TZS',
          'confirmed_amount': int amount,
          'passes_issued': int passes,
          'sales_by_site': List<Object?> rows,
        }
        when amount >= 0 && passes >= 0) {
      final sites = <SiteSales>[];
      final ids = <String>{};
      var sum = 0;
      for (final row in rows) {
        if (row
            case {
              'site_id': String id,
              'name': String name,
              'amount': int total,
            }
            when id.isNotEmpty &&
                name.trim().isNotEmpty &&
                total >= 0 &&
                ids.add(id)) {
          sites.add(SiteSales(name: name, amountTzs: total));
          sum += total;
        } else {
          return null;
        }
      }
      if (sum == amount) return (amount: amount, passes: passes, sites: sites);
    }
    return null;
  }

  Future<int?> _previewTotal(String path) async {
    try {
      final result = await _api.get(
        path,
        query: const {'page': '1', 'per_page': '1'},
      );
      final meta = _mapOf(result['meta']);
      return meta['total'] is num ? (meta['total']! as num).toInt() : null;
    } on OwnerApiException catch (error) {
      if (error.statusCode == 403 ||
          error.statusCode == 0 ||
          error.statusCode >= 500) {
        return null;
      }
      rethrow;
    }
  }

  Future<OwnerProfile> _getCurrentOwner() async {
    final result = await _api.get('$_prefix/me');
    final identity = _mapOf(result['owner']).isNotEmpty
        ? _mapOf(result['owner'])
        : result;
    final businessName = identity['business_name']?.toString() ?? '';
    final email = identity['email']?.toString() ?? '';
    if (businessName.isEmpty || email.isEmpty) {
      throw const OwnerRepositoryException('invalidApiResponse');
    }
    return OwnerProfile(
      businessName: businessName,
      email: email,
      initials: _initials(businessName),
      ownerId: identity['owner_id']?.toString(),
      membershipId: identity['membership_id']?.toString(),
      countryCode: identity['country_code']?.toString(),
      timezone: identity['timezone']?.toString(),
      roles: (identity['roles'] as List<Object?>? ?? const [])
          .map((role) => role.toString())
          .toList(growable: false),
    );
  }

  SignInChallenge _challenge(Map<String, Object?> value) {
    final challengeId = value['challenge_id']?.toString() ?? '';
    if (challengeId.isEmpty) {
      throw const OwnerRepositoryException('invalidApiResponse');
    }
    return SignInChallenge(
      challengeId: challengeId,
      maskedEmail: value['masked_destination']?.toString() ?? '',
      resendAfterSeconds: _integer(value['resend_after_seconds']),
      expiresAt: DateTime.tryParse(value['expires_at']?.toString() ?? ''),
    );
  }

  OwnerRepositoryException _mapError(OwnerApiException error) {
    final ownerNames = <String, String>{};
    if (error.code == 'OWNER_SELECTION_REQUIRED' &&
        error.details['owners'] is List) {
      for (final choice in error.details['owners']! as List) {
        if (choice is Map<String, Object?>) {
          final id = choice['owner_id']?.toString();
          final name = choice['business_name']?.toString();
          if (id != null && id.isNotEmpty && name != null && name.isNotEmpty) {
            ownerNames[id] = name;
          }
        }
      }
    }
    final key = switch (error.code) {
      'AUTH_INVALID' => 'invalidCredentials',
      'OWNER_SELECTION_REQUIRED' => 'ownerSelectionRequired',
      'MFA_CODE_INVALID' => 'invalidCode',
      'MFA_CHALLENGE_INVALID' => 'expiredCode',
      'OWNER_PERMISSION_DENIED' || 'PERMISSION_DENIED' => 'permissionDenied',
      'OWNER_SUBSCRIPTION_EXPIRED' => 'subscriptionExpired',
      'RATE_LIMITED' => 'rateLimited',
      'DUPLICATE_EMAIL' => 'registrationEmailExists',
      'IDEMPOTENCY_CONFLICT' => 'registrationRetryChanged',
      'SUBSCRIPTION_PRICE_UNAVAILABLE' => 'subscriptionPriceUnavailable',
      'PAYMENT_PROVIDER_DISABLED' => 'paymentProviderDisabled',
      'RENEWAL_ALREADY_PENDING' => 'renewalAlreadyPending',
      'ROUTER_INTEGRATION_DISABLED' => 'routerIntegrationUnavailable',
      'ROUTER_GATEWAY_UNAVAILABLE' => 'routerGatewayUnavailable',
      'ROUTER_GATEWAY_INVALID_RESPONSE' => 'routerIdentityMismatch',
      'ROUTER_CONNECTION_CONFLICT' => 'routerConnectionConflict',
      'ROUTER_CONNECTION_CHANGED' => 'routerConnectionChanged',
      'WIFI_NAME_INVALID' => 'guestWifiNameInvalid',
      'WIFI_MODE_CONFLICT' => 'guestWifiConflict',
      'WIFI_MODE_INVALID' => 'guestWifiMismatch',
      'ROUTER_BOOTSTRAP_UNAVAILABLE' => 'routerOnboardingUnavailable',
      'ROUTER_SERIAL_REQUIRED' => 'routerSerialRequired',
      'ROUTER_SERIAL_INVALID' => 'routerSerialInvalid',
      'ROUTER_SERIAL_CONFLICT' => 'routerSerialConflict',
      'ROUTER_ALREADY_CONFIGURED' => 'routerAlreadyConfigured',
      'ROUTER_PAIRING_IN_PROGRESS' => 'routerPairingInProgress',
      'ROUTER_PAIRING_EXPIRED' => 'routerPairingExpired',
      'ROUTER_PAIRING_CONFLICT' => 'routerPairingConflict',
      'ROUTER_ADDRESS_POOL_FULL' => 'routerAddressPoolFull',
      'NETWORK_TELEMETRY_UNAVAILABLE' => 'telemetryUnavailable',
      'VOUCHER_REVOCATION_TRANSPORT_DISABLED' => 'voucherRevocationUnavailable',
      'EXPORT_EXPIRED' => 'reportExpiredHint',
      'EXPORT_FAILED' => 'reportFailed',
      'EXPORT_NOT_READY' => 'reportExportNotReady',
      'VALIDATION_FAILED' => 'validationFailed',
      'RECOVERY_TOKEN_INVALID' ||
      'RECOVERY_TOKEN_EXPIRED' => 'invalidRecoveryLink',
      'INVITATION_INVALID' => 'invalidInvitationLink',
      'API_NOT_CONFIGURED' => 'apiNotConfigured',
      _ when error.statusCode == 0 => 'networkUnavailable',
      _ => 'apiRequestFailed',
    };
    return OwnerRepositoryException(
      key,
      apiCode: error.code,
      ownerIds: error.code == 'OWNER_SELECTION_REQUIRED'
          ? (error.details['owner_ids'] as List<Object?>? ?? const [])
                .map((id) => id.toString())
                .where((id) => id.isNotEmpty)
                .toList(growable: false)
          : const [],
      ownerNames: ownerNames,
    );
  }

  static int? _optionalCount(Object? value) =>
      value is num ? value.toInt() : null;

  static int _integer(Object? value) => value is num ? value.toInt() : 0;

  static SubscriptionSnapshot _subscription(Map<String, Object?> value) =>
      SubscriptionSnapshot(
        status: value['status']?.toString() ?? 'PENDING',
        priceAmount: _integer(value['price_amount']),
        currency: value['currency']?.toString() ?? 'TZS',
        billingInterval: value['billing_interval']?.toString() ?? 'MONTHLY',
        validUntil: DateTime.tryParse(value['valid_until']?.toString() ?? ''),
        currentInvoiceId: value['current_invoice_id']?.toString(),
      );

  static OwnerInvoice _invoice(Map<String, Object?> value) => OwnerInvoice(
    invoiceId: value['invoice_id']?.toString() ?? '',
    amount: _integer(value['amount']),
    currency: value['currency']?.toString() ?? 'TZS',
    status: value['status']?.toString() ?? 'PENDING',
    issuedAt: DateTime.tryParse(value['issued_at']?.toString() ?? ''),
  );

  static RenewalPreview _renewalPreview(Map<String, Object?> value) =>
      RenewalPreview(
        invoiceId: value['invoice_id']?.toString() ?? '',
        amount: _integer(value['amount']),
        currency: value['currency']?.toString() ?? 'TZS',
        invoiceStatus: value['invoice_status']?.toString() ?? 'PENDING',
        entitlementStatus: value['entitlement_status']?.toString() ?? 'UNPAID',
        provider: value['provider']?.toString() ?? 'PALMPESA',
        paymentMethod: value['payment_method']?.toString() ?? 'MOBILE_MONEY',
        phone: value['phone']?.toString(),
        pendingRenewalId: value['pending_renewal_id']?.toString(),
        billingInterval: value['billing_interval']?.toString(),
      );

  static RenewalStatus _renewal(Map<String, Object?> value) => RenewalStatus(
    renewalId: value['renewal_id']?.toString() ?? '',
    invoiceId: value['invoice_id']?.toString() ?? '',
    paymentStatus:
        value['payment_status']?.toString() ?? 'RECONCILIATION_REQUIRED',
    entitlementStatus: value['entitlement_status']?.toString() ?? 'PENDING',
    providerOrderId: value['provider_order_id']?.toString(),
    providerStatus: value['provider_status']?.toString(),
    failureReason: value['failure_reason']?.toString(),
    validUntil: DateTime.tryParse(value['valid_until']?.toString() ?? ''),
  );

  static RouterActionSnapshot _routerAction(Map<String, Object?> value) =>
      RouterActionSnapshot(
        requestId: value['request_id']?.toString() ?? '',
        action: value['action']?.toString() ?? '',
        status: value['status']?.toString() ?? 'UNVERIFIED',
        safeSummary: value['safe_summary']?.toString() ?? '',
        errorCode: value['error_code']?.toString(),
        requestedAt: value['requested_at']?.toString(),
        confirmedAt: DateTime.tryParse(value['confirmed_at']?.toString() ?? ''),
      );

  static RouterConnection _routerConnection(Map<String, Object?> value) =>
      RouterConnection(
        routerId: value['router_id']?.toString() ?? '',
        configured: value['configured'] == true,
        managementIp: value['management_ip']?.toString(),
        username: value['username']?.toString(),
        serialNumber: value['serial_number']?.toString(),
        wireguardPublicKey: value['wireguard_public_key']?.toString(),
        peerStatus: value['peer_status']?.toString(),
        serverPublicKey: value['wireguard_server_public_key']?.toString(),
        endpointHost: value['wireguard_endpoint_host']?.toString(),
        endpointPort: _optionalCount(value['wireguard_endpoint_port']),
        serverIp: value['management_server_ip']?.toString(),
      );

  static RouterOnboarding _routerOnboarding(Map<String, Object?> value) =>
      RouterOnboarding(
        routerId: value['router_id']?.toString() ?? '',
        status: value['status']?.toString() ?? 'NOT_STARTED',
        connectionConfigured: value['connection_configured'] == true,
        automaticSetupAvailable: value['automatic_setup_available'] as bool?,
        restartSetupAvailable: value['restart_setup_available'] == true,
        allowRestart: value['allow_restart'] == true,
        guestSetupAvailable: value['guest_setup_available'] == true,
        guestVerified: value['guest_verified'] == true,
        wifiModes: (value['wifi_modes'] as List?)?.whereType<String>().toList() ??
            const [],
        wifiMode: value['wifi_mode']?.toString() ?? 'EXTERNAL',
        wifiSsid: value['wifi_ssid']?.toString(),
        testCode: value['test_code']?.toString(),
        managementIp: value['management_ip']?.toString(),
        expiresAt: value['expires_at']?.toString(),
        lastErrorCode: value['last_error_code']?.toString(),
        command: value['command']?.toString(),
      );

  static RouterVerification _verification(Map<String, Object?> value) =>
      RouterVerification(
        verificationId: value['verification_id']?.toString() ?? '',
        status: value['status']?.toString() ?? 'UNVERIFIED',
        safeSummary: value['safe_summary']?.toString() ?? '',
        kind: value['kind']?.toString(),
      );

  static OwnerWifiPlan _wifiPlan(Map<String, Object?> value) => OwnerWifiPlan(
    planId: value['plan_id']?.toString() ?? '',
    siteId: value['site_id']?.toString() ?? '',
    name: value['name']?.toString() ?? '',
    priceAmount: _integer(value['price_amount']),
    currency: value['currency']?.toString() ?? 'TZS',
    durationSeconds: _integer(value['duration_seconds']),
    enabled: value['enabled'] == true,
    voucherIssuanceEnabled: value['voucher_issuance_enabled'] == true,
    accessChannel: value['access_channel']?.toString() ?? 'BOTH',
    bandwidthProfileId: value['bandwidth_profile_id']?.toString(),
    siteName: value['site_name']?.toString(),
    bandwidthProfileName: value['bandwidth_profile_name']?.toString(),
    guestWifiName: value['guest_wifi_name']?.toString(),
  );

  static OwnerVoucherBatch _voucherBatch(Map<String, Object?> value) =>
      OwnerVoucherBatch(
        batchId: value['batch_id']?.toString() ?? '',
        siteId: value['site_id']?.toString() ?? '',
        planId: value['plan_id']?.toString() ?? '',
        status: value['status']?.toString() ?? 'FAILED',
        voucherCount: _integer(value['voucher_count']),
        requestedQuantity: _integer(value['requested_quantity']),
        createdAt: DateTime.tryParse(value['created_at']?.toString() ?? ''),
        planName: value['plan_name']?.toString(),
        priceAmount: value['price_amount'] is int
            ? value['price_amount'] as int
            : null,
        currency: value['currency']?.toString(),
        durationSeconds: value['duration_seconds'] is int
            ? value['duration_seconds'] as int
            : null,
        redeemedCount: value['redeemed_count'] is num
            ? _integer(value['redeemed_count'])
            : null,
        unusedCount: value['unused_count'] is num
            ? _integer(value['unused_count'])
            : null,
        revokedCount: value['revoked_count'] is num
            ? _integer(value['revoked_count'])
            : null,
        errorCode: value['error_code']?.toString(),
      );

  static OwnerVoucherExport _voucherExport(Map<String, Object?> value) =>
      OwnerVoucherExport(
        exportId: value['export_id']?.toString() ?? '',
        batchId: value['batch_id']?.toString() ?? '',
        status: value['status']?.toString() ?? 'FAILED',
        downloadPath: value['download_path']?.toString(),
        errorCode: value['error_code']?.toString(),
      );

  static OwnerVoucherRevocation _voucherRevocation(
    Map<String, Object?> value,
  ) => OwnerVoucherRevocation(
    revocationId: value['revocation_id']?.toString() ?? '',
    batchId: value['batch_id']?.toString() ?? '',
    status: value['status']?.toString() ?? 'FAILED',
    requestedCount: _integer(value['requested_count']),
    revokedCount: _integer(value['revoked_count']),
    errorCode: value['error_code']?.toString(),
  );

  static Map<String, Object?> _mapOf(Object? value) =>
      value is Map<String, Object?> ? value : const {};

  static String _initials(String value) {
    final words = value
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty);
    final initials = words.take(2).map((word) => word[0]).join().toUpperCase();
    return initials.isEmpty ? 'WS' : initials;
  }
}

class OwnerRepositoryException implements Exception {
  const OwnerRepositoryException(
    this.messageKey, {
    this.apiCode,
    this.ownerIds = const [],
    this.ownerNames = const {},
  });

  final String messageKey;
  final String? apiCode;
  final List<String> ownerIds;
  final Map<String, String> ownerNames;

  @override
  String toString() => messageKey;
}
