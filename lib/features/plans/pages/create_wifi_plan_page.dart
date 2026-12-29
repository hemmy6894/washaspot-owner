import '../plan_layout.dart';

import 'dart:convert';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../core/data/owner_repositories.dart';
import '../plan_duration.dart';
import 'wifi_plan_detail_page.dart';

class CreateWiFiPlanPage extends StatefulWidget {
  const CreateWiFiPlanPage({super.key, this.siteId, this.initialSiteId});
  final String? initialSiteId;
  final String? siteId;

  @override
  State<CreateWiFiPlanPage> createState() => _CreateWiFiPlanPageState();
}

class _CreateWiFiPlanPageState extends State<CreateWiFiPlanPage> {
  late final TextEditingController _nameController;
  final _priceController = TextEditingController(text: '3,000');
  late Future<List<OwnerSite>> _sites;
  String? _selectedSiteId;
  String? _selectedSiteName;
  String? _wifi;
  PlanDuration _duration = const PlanDuration(24, PlanUnit.hour);
  bool _automaticName = true;
  String? _errorKey;
  bool _isSaving = false;
  String _step = 'edit';
  String _idempotencyKey = _newKey();
  String? _reviewedPayload;
  OwnerWifiPlan? _createdPlan;

  static String _newKey() =>
      'owner-plan-${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(0x7fffffff)}';

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: _duration.defaultName(AppStrings.read(context)),
    );

    _loadSites();
  }

  void _loadSites() {
    _sites = context.read<SiteRepository>().fetchSites().then(
      (items) => items
          .where(
            (site) => widget.siteId == null || site.siteId == widget.siteId,
          )
          .toList(),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  int? get _price =>
      int.tryParse(_priceController.text.replaceAll(',', '').trim());

  void _review() {
    if (!_duration.isValid) return;
    final name = _nameController.text.trim();
    final price = _price;
    if (name.isEmpty ||
        name.length > 120 ||
        _selectedSiteId == null ||
        price == null ||
        price < 0 ||
        price > 100000000) {
      setState(() => _errorKey = 'planDetailsRequired');
      return;
    }
    setState(() {
      final payload = jsonEncode([
        name,
        _selectedSiteId,
        price,
        _duration.seconds,
      ]);
      if (_reviewedPayload != payload) {
        _idempotencyKey = _newKey();
        _reviewedPayload = payload;
      }
      _errorKey = null;
      _step = 'review';
    });
  }

  Future<void> _publish() async {
    if (_isSaving || _step != 'review' || !_duration.isValid) return;
    final siteId = _selectedSiteId;
    final price = _price;
    if (siteId == null || price == null) {
      setState(() => _errorKey = 'planDetailsRequired');
      return;
    }
    final name = _nameController.text.trim();
    setState(() {
      _isSaving = true;
      _errorKey = null;
    });
    try {
      final created = await context.read<WifiPlanRepository>().createPlan(
        siteId: siteId,
        name: name,
        priceAmount: price,
        durationSeconds: _duration.seconds,
        enabled: true,
        idempotencyKey: _idempotencyKey,
      );
      if (created.planId.isEmpty ||
          created.siteId != siteId ||
          created.name != name ||
          created.priceAmount != price ||
          created.durationSeconds != _duration.seconds ||
          !created.enabled) {
        throw const OwnerRepositoryException('invalidApiResponse');
      }
      if (mounted) {
        setState(() {
          _createdPlan = created;
          _step = 'published';
        });
      }
    } on OwnerRepositoryException catch (error) {
      if (mounted) setState(() => _errorKey = error.messageKey);
    } catch (_) {
      if (mounted) setState(() => _errorKey = 'apiRequestFailed');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _back() {
    if (_isSaving) return;
    if (_step == 'review') {
      setState(() {
        _step = 'edit';
        _errorKey = null;
      });
    } else {
      Navigator.of(context).pop(_createdPlan != null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = PlanLayout(context), strings = u.strings;
    final live = _step == 'published', review = _step == 'review';
    final page = u.page(
      live
          ? u.l('Plan published', 'Kifurushi kimechapishwa')
          : review
          ? u.l('Review plan', 'Kagua kifurushi')
          : u.add,
      [
        if (review || live)
          ...u.summary(
            location: _createdPlan?.siteName ?? _selectedSiteName ?? '—',
            wifi: _createdPlan?.guestWifiName ?? _wifi,
            name: _nameController.text.trim(),
            amount: u.money(_price),
            period: _duration.label(strings),
            seconds: _duration.seconds,
            enabled: _createdPlan?.enabled,
            live: live,
            speed: _createdPlan?.bandwidthProfileName,
          )
        else ...[
          u.input(
            u.l('Plan name', 'Jina la kifurushi'),
            _nameController,
            Icons.wifi_rounded,
            changed: (_) => _automaticName = false,
          ),
          FutureBuilder<List<OwnerSite>>(
            future: _sites,
            builder: (context, snap) {
              if (snap.hasError) {
                return u.error(
                  snap.error,
                  retryAction: () => setState(_loadSites),
                );
              }
              if (!snap.hasData) return const LinearProgressIndicator();
              final sites = snap.data!;
              if (sites.isEmpty) {
                return u.pad(
                  u.txt(
                    u.l('Add a location first.', 'Ongeza eneo kwanza.'),
                    15,
                    u.muted,
                  ),
                  0,
                  15,
                );
              }
              void select(OwnerSite s) {
                _selectedSiteId = s.siteId;
                _selectedSiteName = s.name;
                _wifi = s.guestWifiName;
              }

              select(
                sites
                        .where(
                          (s) =>
                              s.siteId ==
                              (_selectedSiteId ?? widget.initialSiteId),
                        )
                        .firstOrNull ??
                    sites.first,
              );
              return u.dropdown(
                u.loc,
                _selectedSiteId,
                {for (final s in sites) s.siteId: s.name},
                (id) {
                  if (id != null) {
                    setState(
                      () => select(sites.firstWhere((s) => s.siteId == id)),
                    );
                  }
                },
                icon: Icons.place_outlined,
              );
            },
          ),
          PlanDurationFields(
            value: _duration,
            onChanged: (value) => setState(() {
              _duration = value;
              if (_automaticName && value.isValid) {
                _nameController.text = value.defaultName(strings);
              }
            }),
          ),
          u.input(
            u.priceLabel,
            _priceController,
            Icons.payments_outlined,
            prefix: 'TZS     ',
            keyboard: TextInputType.number,
          ),
          u.note(
            Icons.schedule_outlined,
            u.l(
              'Time starts when a guest first signs in.',
              'Muda unaanza mgeni anapoingia kwa mara ya kwanza.',
            ),
          ),
        ],
        if (_errorKey != null) u.issue(_errorKey!),
      ],
      onBack: _back,
      actions: [
        u.primary(
          live
              ? u.l('View plan', 'Angalia kifurushi')
              : review
              ? u.l('Publish plan', 'Chapisha kifurushi')
              : u.l('Review plan', 'Kagua kifurushi'),
          arrow: !review && !live,
          ic: live
              ? Icons.wifi
              : review
              ? Icons.done
              : null,
          loading: _isSaving,
          onPressed: live
              ? () async {
                  await Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) =>
                          WiFiPlanDetailPage(planId: _createdPlan!.planId),
                    ),
                  );
                  if (mounted) _back();
                }
              : review
              ? _publish
              : _duration.isValid
              ? _review
              : null,
        ),
        u.secondary(
          live
              ? u.home
              : review
              ? u.l('Back to edit', 'Rudi kuhariri')
              : u.cancel,
          onPressed: _isSaving ? null : _back,
        ),
      ],
    );
    return PopScope(
      canPop: !_isSaving && !review,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _back();
      },
      child: page,
    );
  }
}
