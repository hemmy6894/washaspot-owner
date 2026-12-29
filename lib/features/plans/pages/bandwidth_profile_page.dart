import '../plan_layout.dart';

import 'dart:convert';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../core/data/owner_repositories.dart';

class BandwidthProfilePage extends StatefulWidget {
  const BandwidthProfilePage({super.key, this.siteId});
  final String? siteId;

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
  bool _rename = false;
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
    [...await profiles.fetchBandwidthProfiles()],
    (await plans.fetchPlans())
        .where((p) => widget.siteId == null || p.siteId == widget.siteId)
        .toList(),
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
      _rename = false;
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
            if (_profile != null)
              ListTile(
                title: Text(
                  PlanLayout(sheet).l('Rename profile', 'Badili jina la kasi'),
                ),
                onTap: () {
                  Navigator.pop(sheet);
                  setState(() => _rename = true);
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
      if (!mounted) return;
      if (_profile != null && profile.profileId != _profile!.profileId) {
        throw const OwnerRepositoryException('invalidApiResponse');
      }
      final items = _loaded?.profiles;
      if (items != null) {
        items.removeWhere((p) => p.profileId == profile!.profileId);
        items.insert(0, profile);
      }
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
          _rename = false;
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

  @override
  Widget build(BuildContext context) {
    final u = PlanLayout(context), history = _state == 2, impact = _state == 1;
    final historyLabel = u.l('Speed history', 'Historia ya kasi'),
        review = u.l('Review speed', 'Kagua kasi'),
        back = u.l('Back to profile', 'Rudi kwenye kasi');
    final down = u.l('Download', 'Kupakua'), up = u.l('Upload', 'Kupakia');
    return FutureBuilder<_BandwidthData>(
      future: _data,
      builder: (context, snap) {
        if (snap.hasError) {
          return u.page(u.speed, [
            u.error(snap.error, retryAction: () => setState(_reload)),
          ]);
        }
        if (!snap.hasData) return u.page(u.speed, [u.waiting()]);
        final data = snap.data!;
        _initialize(data);
        final name = _profile?.name == 'Standard'
            ? u.l('Standard', 'Kawaida')
            : _profile?.name ?? u.strings.text('newProfile');
        final plan = _plan?.name ?? '—', site = _plan?.siteName ?? '—';
        final eligible = _preview?['eligible_router_ids'];
        final pending =
            _history.isNotEmpty && _history.first['status'] == 'REQUESTED';
        Widget rateField(
          String label,
          TextEditingController ctrl,
          IconData ic,
        ) => Expanded(
          child: u.input(
            label,
            ctrl,
            ic,
            suffix: 'Mbps',
            enabled: !_busy,
            keyboard: const TextInputType.numberWithOptions(decimal: true),
          ),
        );
        return PopScope(
          canPop: !_busy && _state == 0,
          onPopInvokedWithResult: (popped, _) {
            if (!popped) _back();
          },
          child: u.page(
            history
                ? historyLabel
                : impact
                ? review
                : u.speed,
            [
              u.marker(
                history ? '$site  ·  $name' : site,
                Icons.place_outlined,
              ),
              u.gap(20),
              if (!history && !impact) ...[
                u.selector(
                  u.profile,
                  name,
                  Icons.speed_rounded,
                  _busy ? null : () => _profileChoices(data),
                ),
                if (_profile == null || _rename)
                  u.input(
                    u.l('Profile name', 'Jina la kasi'),
                    _name,
                    Icons.edit_outlined,
                    enabled: !_busy,
                  ),
                u.selector(
                  u.plan,
                  plan,
                  Icons.wifi_rounded,
                  _busy || data.plans.isEmpty ? null : () => _planChoices(data),
                ),
                u.lane([
                  rateField(down, _download, Icons.south),
                  u.sp(12),
                  rateField(up, _upload, Icons.north),
                ]),
                u.note(
                  Icons.info_outline_rounded,
                  u.l(
                    'These limits apply to each guest.',
                    'Kasi hii ni kwa kila mgeni.',
                  ),
                ),
              ] else ...[
                if (_profile != null)
                  u.box(
                    u.lane([
                      u.score(
                        Icons.south_rounded,
                        '${_speed(_profile!.downloadKbps)} Mbps',
                        down,
                      ),
                      Container(width: 1, height: 55, color: u.border),
                      u.score(
                        Icons.north_rounded,
                        '${_speed(_profile!.uploadKbps)} Mbps',
                        up,
                      ),
                    ]),
                    x: 10,
                  ),
                u.gap(21),
                if (impact) ...[
                  u.rows([
                    (u.l('Profile', 'Aina'), name),
                    (u.plan, plan),
                    (
                      u.l('Eligible routers', 'Ruta zinazofaa'),
                      eligible is List ? eligible.length.toString() : '—',
                    ),
                  ]),
                  u.gap(21),
                  u.banner(
                    Icons.info_outline,
                    u.l('Preview only', 'Hakiki tu'),
                    u.l(
                      'Speed changes are unavailable on this router.',
                      'Kasi haiwezi kubadilishwa kwenye ruta hii.',
                    ),
                    warn: true,
                  ),
                  if (_preview?['conflicts'] is List &&
                      (_preview!['conflicts'] as List).isNotEmpty) ...[
                    u.gap(12),
                    u.note(
                      Icons.info_outline,
                      u.l(
                        'Some routers are unavailable.',
                        'Baadhi ya ruta hazipatikani.',
                      ),
                      warn: true,
                    ),
                  ],
                ] else ...[
                  u.h(u.l('Recent changes', 'Mabadiliko ya karibuni')),
                  u.gap(11),
                  if (_history.isEmpty)
                    u.txt(u.strings.text('noAppliedStatusYet'), 15, u.muted)
                  else
                    u.group([
                      for (final item in _history) _entry(u, plan, item),
                    ]),
                  if (pending) ...[
                    u.gap(17),
                    u.note(
                      Icons.info_outline,
                      u.l(
                        'Waiting for the router to confirm.',
                        'Tunasubiri uthibitisho wa ruta.',
                      ),
                    ),
                  ],
                ],
              ],
              if (_errorKey != null) u.issue(_errorKey!),
            ],
            onBack: _back,
            actions: [
              u.primary(
                impact
                    ? back
                    : history
                    ? u.check
                    : review,
                ic: history
                    ? Icons.refresh
                    : impact
                    ? Icons.arrow_back
                    : Icons.speed,
                onPressed: impact
                    ? _back
                    : history
                    ? _openHistory
                    : _review,
                loading: _busy,
              ),
              u.secondary(
                history ? back : historyLabel,
                onPressed: _busy
                    ? null
                    : history
                    ? _back
                    : _openHistory,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _entry(PlanLayout u, String plan, Map<String, Object?> entry) {
    final state = entry['status'];
    final date = DateTime.tryParse(
      (entry['completed_at'] ?? entry['requested_at'] ?? '').toString(),
    );
    final (label, level) = switch (state) {
      'CONFIRMED' => (u.l('Verified', 'Imethibitishwa'), 0),
      'REQUESTED' => (u.l('Pending', 'Inasubiri'), 1),
      'FAILED' => (u.l('Failed', 'Imeshindikana'), 2),
      _ => (u.l('Unverified', 'Haijathibitishwa'), 1),
    };
    return u.item(
      level == 0
          ? Icons.done
          : level == 1
          ? Icons.schedule_rounded
          : Icons.error_outline,
      entry['router_name']?.toString() ?? plan,
      u.when(date, time: true),
      status: label,
      level: level,
      arrow: false,
    );
  }
}
