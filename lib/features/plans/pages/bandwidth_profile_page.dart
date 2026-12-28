import 'dart:convert';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_controller.dart';
import '../../../app/app_strings.dart';
import '../../../app/washaspot_theme.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/owner_bottom_navigation.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/secondary_text_button.dart';

class BandwidthProfilePage extends StatefulWidget {
  const BandwidthProfilePage({super.key});

  @override
  State<BandwidthProfilePage> createState() => _BandwidthProfilePageState();
}

class _BandwidthData {
  const _BandwidthData(this.profiles, this.plans);
  final List<OwnerBandwidthProfile> profiles;
  final List<OwnerWifiPlan> plans;
}

class _BandwidthProfilePageState extends State<BandwidthProfilePage> {
  final _name = TextEditingController();
  final _download = TextEditingController();
  final _upload = TextEditingController();
  late Future<_BandwidthData> _data;
  _BandwidthData? _loaded;
  OwnerBandwidthProfile? _profile;
  OwnerWifiPlan? _plan;
  Map<String, Object?>? _preview;
  List<Map<String, Object?>> _history = const [];
  String? _savedValues;
  String? _pendingCreateValues;
  String _createKey = _newKey();
  String? _errorKey;
  bool _busy = false;
  bool _deploymentBlocked = false;
  int _state = 0; // 0: page 21, 1: state 21A, 2: state 21B

  static String _newKey() =>
      'owner-profile-${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(0x7fffffff)}';

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    final profiles = context.read<BandwidthRepository>();
    final plans = context.read<WifiPlanRepository>();
    _data = _fetchData(profiles, plans);
  }

  Future<_BandwidthData> _fetchData(
    BandwidthRepository profiles,
    WifiPlanRepository plans,
  ) async => _BandwidthData(
    await profiles.fetchBandwidthProfiles(),
    await plans.fetchPlans(),
  );

  @override
  void dispose() {
    _name.dispose();
    _download.dispose();
    _upload.dispose();
    super.dispose();
  }

  String _speed(int kbps) {
    final mbps = kbps / 1000;
    return mbps == mbps.roundToDouble() ? '${mbps.toInt()}' : '$mbps';
  }

  String _values(String name, int down, int up) => jsonEncode([name, down, up]);

  void _chooseProfile(OwnerBandwidthProfile? profile) {
    setState(() {
      _profile = profile;
      _name.text = profile?.name ?? '';
      _download.text = profile == null ? '' : _speed(profile.downloadKbps);
      _upload.text = profile == null ? '' : _speed(profile.uploadKbps);
      _savedValues = profile == null
          ? null
          : _values(profile.name, profile.downloadKbps, profile.uploadKbps);
      _pendingCreateValues = null;
      _preview = null;
      _errorKey = null;
    });
  }

  void _initialize(_BandwidthData data) {
    if (identical(_loaded, data)) return;
    _loaded = data;
    _plan ??= data.plans.firstOrNull;
    if (_profile == null && data.profiles.isNotEmpty) {
      final first = data.profiles.first;
      _profile = first;
      _name.text = first.name;
      _download.text = _speed(first.downloadKbps);
      _upload.text = _speed(first.uploadKbps);
      _savedValues = _values(first.name, first.downloadKbps, first.uploadKbps);
    }
  }

  void _profileChoices(_BandwidthData data) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheet) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              title: Text(AppStrings.of(sheet).text('newProfile')),
              onTap: () {
                Navigator.of(sheet).pop();
                _chooseProfile(null);
              },
            ),
            for (final profile in data.profiles)
              ListTile(
                title: Text(profile.name),
                subtitle: Text(
                  '${_speed(profile.downloadKbps)} Mbps / ${_speed(profile.uploadKbps)} Mbps',
                ),
                onTap: () {
                  Navigator.of(sheet).pop();
                  _chooseProfile(profile);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _planChoices(_BandwidthData data) {
    if (data.plans.isEmpty) return;
    showModalBottomSheet<void>(
      context: context,
      builder: (sheet) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final plan in data.plans)
              ListTile(
                title: Text(plan.name),
                subtitle: Text(
                  plan.siteName ??
                      AppStrings.of(sheet).text('locationNotReported'),
                ),
                onTap: () {
                  Navigator.of(sheet).pop();
                  setState(() {
                    _plan = plan;
                    _preview = null;
                    _errorKey = null;
                  });
                },
              ),
          ],
        ),
      ),
    );
  }

  int? _kbps(String input) {
    final mbps = double.tryParse(input.trim());
    if (mbps == null || !mbps.isFinite || mbps <= 0 || mbps > 100000) {
      return null;
    }
    final value = (mbps * 1000).round();
    return value > 0 && value <= 100000000 ? value : null;
  }

  Future<void> _review() async {
    if (_busy) return;
    final name = _name.text.trim();
    final down = _kbps(_download.text);
    final up = _kbps(_upload.text);
    final plan = _plan;
    if (name.isEmpty || name.length > 120 || down == null || up == null) {
      setState(() => _errorKey = 'bandwidthValuesInvalid');
      return;
    }
    if (plan == null) {
      setState(() => _errorKey = 'noPlansAvailable');
      return;
    }
    final repository = context.read<BandwidthRepository>();
    setState(() {
      _busy = true;
      _errorKey = null;
    });
    try {
      var profile = _profile;
      final values = _values(name, down, up);
      if (profile == null) {
        if (_pendingCreateValues != values) {
          _createKey = _newKey();
          _pendingCreateValues = values;
        }
        profile = await repository.createBandwidthProfile(
          name: name,
          downloadKbps: down,
          uploadKbps: up,
          idempotencyKey: _createKey,
        );
      } else if (_savedValues != values) {
        profile = await repository.updateBandwidthProfile(
          profileId: profile.profileId,
          name: name,
          downloadKbps: down,
          uploadKbps: up,
        );
      }
      if (profile.profileId.isEmpty ||
          profile.name != name ||
          profile.downloadKbps != down ||
          profile.uploadKbps != up ||
          profile.status != 'ACTIVE') {
        throw const OwnerRepositoryException('invalidApiResponse');
      }
      // A failed preview must not cause a second profile create.
      _profile = profile;
      _savedValues = values;
      final preview = await repository.previewBandwidthApplication(
        planId: plan.planId,
        profileId: profile.profileId,
      );
      if (preview['preview_id']?.toString().isEmpty != false ||
          preview['plan_id'] != plan.planId ||
          preview['bandwidth_profile_id'] != profile.profileId) {
        throw const OwnerRepositoryException('invalidApiResponse');
      }
      if (mounted) {
        setState(() {
          _preview = preview;
          _deploymentBlocked = false;
          _state = 1;
        });
      }
    } on OwnerRepositoryException catch (error) {
      if (mounted) setState(() => _errorKey = error.messageKey);
    } catch (_) {
      if (mounted) setState(() => _errorKey = 'bandwidthLoadFailed');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openHistory() async {
    if (_busy) return;
    final plan = _plan;
    if (plan == null) {
      setState(() => _errorKey = 'noPlansAvailable');
      return;
    }
    setState(() {
      _busy = true;
      _errorKey = null;
    });
    try {
      final history = await context
          .read<BandwidthRepository>()
          .fetchBandwidthApplicationHistory(plan.planId);
      if (mounted) {
        setState(() {
          _history = history;
          _state = 2;
        });
      }
    } on OwnerRepositoryException catch (error) {
      if (mounted) setState(() => _errorKey = error.messageKey);
    } catch (_) {
      if (mounted) setState(() => _errorKey = 'bandwidthLoadFailed');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _back() {
    if (_busy) return;
    if (_state == 0) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _state = 0;
        _errorKey = null;
      });
    }
  }

  void _selectTab(int index) {
    if (_busy) return;
    final app = context.read<AppController>();
    Navigator.of(context).pop();
    app.requestTab(index);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: OwnerAppBar(
        title: strings.text(
          _state == 0
              ? 'bandwidthProfile'
              : _state == 1
              ? 'reviewDeployment'
              : 'bandwidthDeployment',
        ),
        leading: BackButton(onPressed: _back),
        showDivider: true,
      ),
      bottomNavigationBar: OwnerBottomNavigation(
        selectedIndex: 2,
        hasAccess: context.watch<AppController>().hasSubscriptionAccess,
        onDestinationSelected: _selectTab,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
          child: FutureBuilder<_BandwidthData>(
            future: _data,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                final error = snapshot.error;
                return Column(
                  children: [
                    Text(
                      strings.text(
                        error is OwnerRepositoryException
                            ? error.messageKey
                            : 'bandwidthLoadFailed',
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(_reload),
                      child: Text(strings.text('retry')),
                    ),
                  ],
                );
              }
              final data = snapshot.data!;
              _initialize(data);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.zero,
                      children: _state == 0
                          ? _editWidgets(data, strings, theme)
                          : _state == 1
                          ? _reviewWidgets(strings)
                          : _historyWidgets(strings),
                    ),
                  ),
                  const Divider(height: 17),
                  if (_errorKey case final error?) ...[
                    Text(
                      strings.text(error),
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                    const SizedBox(height: 8),
                  ],
                  PrimaryButton(
                    label: strings.text(
                      _state == 0
                          ? 'reviewDeployment'
                          : _state == 1
                          ? 'confirmDeployment'
                          : 'checkStatus',
                    ),
                    isLoading: _busy,
                    onPressed: _state == 0
                        ? _review
                        : _state == 1
                        ? () => setState(() => _deploymentBlocked = true)
                        : _openHistory,
                  ),
                  const SizedBox(height: 5),
                  SecondaryTextButton(
                    label: strings.text(
                      _state == 0 ? 'viewPolicyHistory' : 'backToProfile',
                    ),
                    foregroundColor: context.ownerColors.accent,
                    onPressed: _busy
                        ? null
                        : _state == 0
                        ? _openHistory
                        : _back,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  List<Widget> _editWidgets(
    _BandwidthData data,
    AppStrings strings,
    ThemeData theme,
  ) => [
    Text(
      strings.text('bandwidthProfileHint'),
      style: theme.textTheme.bodySmall,
    ),
    const SizedBox(height: 24),
    Text(strings.text('profileName'), style: theme.textTheme.labelLarge),
    const SizedBox(height: 6),
    TextField(
      controller: _name,
      maxLength: 120,
      decoration: InputDecoration(
        counterText: '',
        hintText: 'Standard',
        suffixIcon: IconButton(
          tooltip: strings.text('chooseProfile'),
          onPressed: () => _profileChoices(data),
          icon: const Icon(Icons.arrow_drop_down_rounded),
        ),
      ),
    ),
    const SizedBox(height: 12),
    Text(strings.text('downloadUpload'), style: theme.textTheme.labelLarge),
    const SizedBox(height: 6),
    Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border.all(color: theme.colorScheme.outline),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: [
          Expanded(child: _speedField(_download, '10')),
          Text('/', style: theme.textTheme.bodyMedium),
          Expanded(child: _speedField(_upload, '5')),
        ],
      ),
    ),
    const SizedBox(height: 14),
    Semantics(
      button: true,
      label: strings.text('choosePlan'),
      child: InkWell(
        onTap: () => _planChoices(data),
        borderRadius: BorderRadius.circular(15),
        child: _BandwidthCard(
          title: strings.text('reviewImpactTitle'),
          detail: data.plans.isEmpty
              ? strings.text('noPlansAvailable')
              : strings.text('reviewImpactHint'),
        ),
      ),
    ),
  ];

  Widget _speedField(TextEditingController controller, String hint) =>
      TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          hintText: hint,
          suffixText: 'Mbps',
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          fillColor: Colors.transparent,
        ),
      );

  List<Widget> _reviewWidgets(AppStrings strings) => [
    Text(
      '${_profile?.name ?? _name.text} · ${_plan?.siteName ?? strings.text('locationNotReported')}',
      style: Theme.of(context).textTheme.bodySmall,
    ),
    const SizedBox(height: 18),
    _BandwidthCard(
      title:
          '${_speed(_profile?.downloadKbps ?? 0)} Mbps down · ${_speed(_profile?.uploadKbps ?? 0)} Mbps up',
      detail: strings.text('appliesToEligibleRouters'),
    ),
    const SizedBox(height: 12),
    NoticeCard(
      title: strings.text('guestExpiryUnchanged'),
      message: strings.text('appliedStatusAfterVerification'),
      color: context.ownerColors.warning,
      surface: context.ownerColors.warningSurface,
      icon: null,
      showAccentBar: true,
    ),
    if (_preview?['eligible_router_ids'] case final List<Object?> routers?) ...[
      const SizedBox(height: 12),
      Text('${strings.text('eligibleRouterCount')}: ${routers.length}'),
    ],
    for (final conflict
        in (_preview?['conflicts'] as List<Object?>? ?? const [])
            .whereType<Map<String, Object?>>())
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(conflict['message']?.toString() ?? ''),
      ),
    if (_deploymentBlocked) ...[
      const SizedBox(height: 12),
      NoticeCard(
        title: strings.text('deploymentUnavailableTitle'),
        message: strings.text('bandwidthDeploymentUnavailable'),
        color: context.ownerColors.danger,
        surface: context.ownerColors.dangerSurface,
        icon: null,
        showAccentBar: true,
      ),
    ],
  ];

  List<Widget> _historyWidgets(AppStrings strings) => [
    Text(
      '${_profile?.name ?? strings.text('bandwidthProfile')} · ${_plan?.siteName ?? strings.text('locationNotReported')}',
      style: Theme.of(context).textTheme.bodySmall,
    ),
    const SizedBox(height: 18),
    if (_history.isEmpty || _history.first['is_previous'] == true)
      NoticeCard(
        title: strings.text('verificationPending'),
        message: strings.text('noAppliedStatusYet'),
        color: context.ownerColors.warning,
        surface: context.ownerColors.warningSurface,
        icon: null,
        showAccentBar: true,
      ),
    for (final item in _history) ...[
      const SizedBox(height: 12),
      _BandwidthCard(
        title: '${strings.text('previousUpdate')} · ${_historyDate(item)}',
        detail: _historyDetail(item, strings),
      ),
    ],
  ];

  String _historyDate(Map<String, Object?> item) {
    final stamp = DateTime.tryParse(
      item['completed_at']?.toString() ??
          item['requested_at']?.toString() ??
          '',
    );
    if (stamp == null) return AppStrings.of(context).text('notReported');
    final local = stamp.toLocal();
    return '${local.day.toString().padLeft(2, '0')} ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }

  String _historyDetail(Map<String, Object?> item, AppStrings strings) {
    final status = item['status']?.toString() ?? 'UNVERIFIED';
    final label = switch (status) {
      'CONFIRMED' => strings.text('bandwidthVerified'),
      'REQUESTED' => strings.text('verificationPending'),
      'FAILED' => strings.text('bandwidthFailed'),
      _ => strings.text('bandwidthUnverified'),
    };
    final router = item['router_name']?.toString();
    if (router == null || router.isEmpty) return label;
    if (status == 'CONFIRMED') {
      return strings
          .text('bandwidthVerifiedOnRouter')
          .replaceAll('{router}', router);
    }
    return '$label · $router';
  }
}

class _BandwidthCard extends StatelessWidget {
  const _BandwidthCard({required this.title, required this.detail});
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: double.infinity,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleSmall),
              const SizedBox(height: 3),
              Text(detail, style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
