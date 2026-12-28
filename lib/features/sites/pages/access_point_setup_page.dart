import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../app/app_controller.dart';
import '../../../app/washaspot_theme.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/owner_bottom_navigation.dart';
import '../../../shared/widgets/primary_button.dart';
import 'access_point_detail_page.dart';

class AccessPointSetupPage extends StatefulWidget {
  const AccessPointSetupPage({super.key, required this.siteName, this.siteId});

  final String siteName;
  final String? siteId;

  @override
  State<AccessPointSetupPage> createState() => _AccessPointSetupPageState();
}

class _AccessPointSetupPageState extends State<AccessPointSetupPage> {
  final _label = TextEditingController();
  String? _deviceType;
  late String _idempotencyKey = _newKey();
  bool _saving = false;
  String? _errorKey;
  OwnerAccessPoint? _saved;
  ({String name, String deviceType})? _submittedDetails;
  bool _requiresReview = false;

  String _newKey() =>
      'ap-${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}-${Random.secure().nextInt(0x7fffffff).toRadixString(36)}';

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || _saved != null) return;
    final siteId = widget.siteId;
    if (siteId == null || siteId.isEmpty) {
      setState(() => _errorKey = 'siteDetailsNeedId');
      return;
    }
    final name = _label.text.trim();
    final deviceType = _deviceType;
    if (name.isEmpty || deviceType == null) {
      setState(() => _errorKey = 'apSetupRequired');
      return;
    }
    final details = (name: name, deviceType: deviceType);
    if (_submittedDetails != null && _submittedDetails != details) {
      setState(() {
        _requiresReview = true;
        _errorKey = 'apRetryReview';
      });
      return;
    }
    _submittedDetails ??= details;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _errorKey = null;
    });
    try {
      final result = await context.read<SiteRepository>().registerAccessPoint(
        siteId: siteId,
        name: name,
        deviceType: deviceType,
        idempotencyKey: _idempotencyKey,
      );
      if (!mounted) return;
      setState(() => _saved = result);
    } on OwnerRepositoryException catch (error) {
      if (mounted) {
        setState(() {
          _requiresReview = error.apiCode == 'IDEMPOTENCY_CONFLICT';
          _errorKey = _requiresReview ? 'apRetryReview' : error.messageKey;
          if (error.apiCode == 'VALIDATION_FAILED') {
            _submittedDetails = null;
            _idempotencyKey = _newKey();
          }
        });
      }
    } catch (_) {
      if (mounted) setState(() => _errorKey = 'apiRequestFailed');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _openDetail(OwnerAccessPoint accessPoint) async {
    final backToSite = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => AccessPointDetailPage(
          siteName: widget.siteName,
          siteId: widget.siteId,
          accessPoint: accessPoint,
        ),
      ),
    );
    if (mounted && backToSite == true) Navigator.of(context).pop(true);
  }

  void _backToLocation() => Navigator.of(context).pop(true);

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final saved = _saved;
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: OwnerAppBar(
          title: strings.text(
            saved == null ? 'addAccessPoint' : 'accessPointAdded',
          ),
          showDivider: true,
          leading: _saving ? const SizedBox.shrink() : null,
        ),
        bottomNavigationBar: OwnerBottomNavigation(
          selectedIndex: 1,
          hasAccess: context.watch<AppController>().hasSubscriptionAccess,
          onDestinationSelected: (index) {
            if (_saving) return;
            final app = context.read<AppController>();
            Navigator.of(context).popUntil((route) => route.isFirst);
            app.requestTab(index);
          },
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
                  children: [
                    Text(
                      '${widget.siteName} · ${saved?.name ?? strings.text('monitoringSetup')}',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 20),
                    if (saved == null) ...[
                      Text(
                        strings.text('deviceLabel'),
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _label,
                        enabled: !_saving,
                        maxLength: 120,
                        decoration: InputDecoration(
                          hintText: strings.text('lobbyAccessPoint'),
                          counterText: '',
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        strings.text('monitoringDevice'),
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue: _deviceType,
                        hint: Text(strings.text('selectCompatibleDevice')),
                        items: [
                          DropdownMenuItem(
                            value: 'MIKROTIK_ROUTEROS',
                            child: Text(strings.text('mikrotikApDevice')),
                          ),
                          DropdownMenuItem(
                            value: 'OTHER',
                            child: Text(strings.text('otherApDevice')),
                          ),
                        ],
                        onChanged: _saving
                            ? null
                            : (value) => setState(() {
                                _deviceType = value;
                              }),
                      ),
                      const SizedBox(height: 12),
                      NoticeCard(
                        title: strings.text('onlySupportedDevicesReportTitle'),
                        message: strings.text('onlySupportedDevicesReport'),
                        color: theme.colorScheme.onSurface,
                        surface: theme.colorScheme.surface,
                        borderColor: theme.colorScheme.outline,
                        icon: null,
                      ),
                    ] else
                      NoticeCard(
                        title: strings.text('monitoringNotAvailableYet'),
                        message: strings.text('monitoringWaitTelemetry'),
                        color: context.ownerColors.warning,
                        surface: context.ownerColors.warningSurface,
                        showAccentBar: true,
                      ),
                    if (_errorKey != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        strings.text(_errorKey!),
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ],
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 8),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(color: theme.colorScheme.outline),
                  ),
                ),
                child: Column(
                  children: [
                    PrimaryButton(
                      label: strings.text(
                        saved == null
                            ? (_requiresReview
                                  ? 'backToLocation'
                                  : 'saveAndCheckSupport')
                            : 'checkMonitoringStatus',
                      ),
                      onPressed: _saving
                          ? null
                          : saved == null
                          ? (_requiresReview ? _backToLocation : _save)
                          : () => _openDetail(saved),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: context.ownerColors.accent,
                      ),
                      onPressed: _saving
                          ? null
                          : saved != null || _submittedDetails != null
                          ? _backToLocation
                          : () => Navigator.of(context).pop(false),
                      child: Text(
                        strings.text(
                          saved == null && _submittedDetails == null
                              ? 'cancel'
                              : 'backToLocation',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
