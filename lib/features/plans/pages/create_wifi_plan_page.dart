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
import '../plan_duration.dart';
import 'wifi_plan_detail_page.dart';

class CreateWiFiPlanPage extends StatefulWidget {
  const CreateWiFiPlanPage({super.key, this.siteId});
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

  void _selectTab(int index) {
    if (_isSaving) return;
    final app = context.read<AppController>();
    Navigator.of(context).pop(_createdPlan != null);
    app.requestTab(index);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final isReview = _step == 'review';
    final isPublished = _step == 'published';
    final siteName =
        _createdPlan?.siteName ??
        _selectedSiteName ??
        strings.text('locationNotReported');
    return Scaffold(
      appBar: OwnerAppBar(
        title: strings.text(
          isPublished
              ? 'planPublished'
              : isReview
              ? 'reviewWifiPlan'
              : 'createPlan',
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: isPublished
                      ? [
                          Text(siteName, style: theme.textTheme.bodySmall),
                          const SizedBox(height: 18),
                          NoticeCard(
                            title: _createdPlan!.name,
                            message: strings.text('planNowAvailable'),
                            color: context.ownerColors.success,
                            surface: context.ownerColors.successSurface,
                            icon: null,
                            showAccentBar: true,
                          ),
                        ]
                      : isReview
                      ? [
                          Text(
                            strings.text('newPlanNotPublished'),
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 18),
                          _PlanReviewCard(
                            title: _nameController.text.trim(),
                            detail:
                                '$siteName · ${strings.text('voucherOnlinePaymentForm')}',
                          ),
                          const SizedBox(height: 12),
                          _PlanReviewCard(
                            title:
                                '${strings.text('guestPrice')} · TZS ${_priceController.text.trim()}',
                            detail:
                                '${_duration.label(strings)} ${strings.text('fromFirstSignIn')}',
                          ),
                        ]
                      : [
                          Text(
                            strings.text('setGuestPassRules'),
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 22),
                          Text(
                            strings.text('planName'),
                            style: theme.textTheme.labelLarge,
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            controller: _nameController,
                            onChanged: (_) => _automaticName = false,
                            maxLength: 120,
                            decoration: const InputDecoration(counterText: ''),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            strings.text('location'),
                            style: theme.textTheme.labelLarge,
                          ),
                          const SizedBox(height: 6),
                          FutureBuilder<List<OwnerSite>>(
                            future: _sites,
                            builder: (context, snapshot) {
                              if (snapshot.connectionState !=
                                  ConnectionState.done) {
                                return const LinearProgressIndicator();
                              }
                              if (snapshot.hasError) {
                                final error = snapshot.error;
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      strings.text(
                                        error is OwnerRepositoryException
                                            ? error.messageKey
                                            : 'apiRequestFailed',
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () => setState(_loadSites),
                                      child: Text(strings.text('retry')),
                                    ),
                                  ],
                                );
                              }
                              final sites =
                                  snapshot.data ?? const <OwnerSite>[];
                              if (sites.isEmpty) {
                                return Text(strings.text('noLocationsYet'));
                              }
                              final selected =
                                  sites.any(
                                    (site) => site.siteId == _selectedSiteId,
                                  )
                                  ? sites.firstWhere(
                                      (site) => site.siteId == _selectedSiteId,
                                    )
                                  : sites.first;
                              _selectedSiteId = selected.siteId;
                              _selectedSiteName = selected.name;
                              return DropdownButtonFormField<String>(
                                isExpanded: true,
                                initialValue: selected.siteId,
                                items: [
                                  for (final site in sites)
                                    DropdownMenuItem(
                                      value: site.siteId,
                                      child: Text(
                                        site.name,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                ],
                                onChanged: (value) {
                                  if (value == null) return;
                                  final site = sites.firstWhere(
                                    (item) => item.siteId == value,
                                  );
                                  setState(() {
                                    _selectedSiteId = site.siteId;
                                    _selectedSiteName = site.name;
                                  });
                                },
                              );
                            },
                          ),
                          const SizedBox(height: 18),
                          PlanDurationFields(
                            value: _duration,
                            onChanged: (duration) => setState(() {
                              _duration = duration;
                              if (_automaticName && duration.isValid) {
                                _nameController.text = duration.defaultName(
                                  strings,
                                );
                              }
                            }),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            strings.text('guestPrice'),
                            style: theme.textTheme.labelLarge,
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            controller: _priceController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              prefixText: 'TZS ',
                            ),
                          ),
                          const SizedBox(height: 12),
                          _PlanReviewCard(
                            title: strings.text('expiryRule'),
                            detail:
                                '${strings.text('startsOnFirstSignIn')} ${strings.text('expiryNeverPauses')}',
                          ),
                        ],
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
                  isPublished
                      ? 'viewWifiPlan'
                      : isReview
                      ? 'publishPlan'
                      : 'previewAndPublish',
                ),
                onPressed: isPublished
                    ? () => Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              WiFiPlanDetailPage(planId: _createdPlan!.planId),
                        ),
                      )
                    : isReview
                    ? _publish
                    : _duration.isValid
                    ? _review
                    : null,
                isLoading: _isSaving,
              ),
              if (isReview || isPublished) ...[
                const SizedBox(height: 5),
                SecondaryTextButton(
                  label: strings.text(
                    isReview ? 'backToEdit' : 'backToPlansShort',
                  ),
                  foregroundColor: context.ownerColors.accent,
                  onPressed: _isSaving ? null : _back,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PlanReviewCard extends StatelessWidget {
  const _PlanReviewCard({required this.title, required this.detail});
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
