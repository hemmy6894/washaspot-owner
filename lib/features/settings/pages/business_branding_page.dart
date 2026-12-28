import 'dart:math';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../app/washaspot_theme.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/secondary_text_button.dart';

enum _BrandingState { overview, edit, preview, confirm, published }

class BusinessBrandingPage extends StatefulWidget {
  const BusinessBrandingPage({super.key});
  @override
  State<BusinessBrandingPage> createState() => _BusinessBrandingPageState();
}

class _BusinessBrandingPageState extends State<BusinessBrandingPage> {
  _BrandingState _state = _BrandingState.overview;
  final _displayNameController = TextEditingController();
  late Future<(OwnerSite, Map<String, Object?>)> _initial;
  OwnerSite? _site;
  Map<String, Object?> _branding = const {};
  Map<String, Object?>? _portalPreview;
  Color? _accent;
  String? _error;
  String? _publishKey;
  String? _logoAssetId;
  String? _logoFilename;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _initial = _loadInitial();
  }

  Future<(OwnerSite, Map<String, Object?>)> _loadInitial() async {
    final siteRepository = context.read<SiteRepository>();
    final settingsRepository = context.read<OwnerSettingsRepository>();
    final sites = await siteRepository.fetchSites();
    if (sites.isEmpty) throw const OwnerRepositoryException('noSitesAvailable');
    final branding = await settingsRepository.fetchBranding(sites.first.siteId);
    return (sites.first, branding);
  }

  @override
  void dispose() {
    _displayNameController.dispose();
    super.dispose();
  }

  Future<void> _saveDraft(AppStrings strings) async {
    final site = _site;
    if (site == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      _branding = await context.read<OwnerSettingsRepository>().updateBranding(
        siteId: site.siteId,
        body: {
          if (_logoAssetId != null) 'logo_asset_id': _logoAssetId,
          'primary_color':
              '#${(_accent ?? context.ownerColors.accent).toARGB32().toRadixString(16).substring(2).toUpperCase()}',
          'welcome_text_en': _displayNameController.text.trim(),
          'welcome_text_sw':
              _branding['welcome_text_sw']?.toString() ??
              'Karibu kwenye Wi-Fi ya wageni',
        },
      );
      if (mounted) setState(() => _state = _BrandingState.preview);
    } catch (_) {
      if (mounted) setState(() => _error = strings.text('brandingSaveFailed'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _uploadLogo(AppStrings strings) async {
    final site = _site;
    if (site == null || _busy) return;
    try {
      final repository = context.read<OwnerSettingsRepository>();
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['png', 'jpg', 'jpeg', 'webp'],
      );
      if (file == null) return;
      if (!mounted) return;
      final bytes = await file.readAsBytes();
      if (bytes.length > 2 * 1024 * 1024) {
        setState(() => _error = strings.text('logoTooLarge'));
        return;
      }
      if (bytes.isEmpty) {
        setState(() => _error = strings.text('logoUploadFailed'));
        return;
      }
      setState(() {
        _busy = true;
        _error = null;
      });
      final asset = await repository.uploadBrandingAsset(
        siteId: site.siteId,
        filename: file.name,
        bytes: bytes,
      );
      final assetId = asset['asset_id']?.toString();
      if (assetId == null || assetId.isEmpty) {
        throw const OwnerRepositoryException('invalidApiResponse');
      }
      if (mounted) {
        setState(() {
          _logoAssetId = assetId;
          _logoFilename = file.name;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _error = strings.text('logoUploadFailed'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _preview(AppStrings strings) async {
    final site = _site;
    if (site == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      _portalPreview = await context
          .read<OwnerSettingsRepository>()
          .previewGuestPortal(
            siteId: site.siteId,
            locale: strings.locale.languageCode,
            version: 'DRAFT',
          );
      if (mounted) setState(() => _state = _BrandingState.confirm);
    } catch (_) {
      if (mounted) {
        setState(() => _error = strings.text('brandingPreviewFailed'));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _publish(AppStrings strings) async {
    final site = _site;
    final version = (_branding['draft_version'] as num?)?.toInt();
    if (site == null || version == null) {
      setState(() => _error = strings.text('brandingDraftMissing'));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      _publishKey ??=
          'brand-${site.siteId}-$version-${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 32)}';
      final result = await context
          .read<OwnerSettingsRepository>()
          .publishBranding(
            siteId: site.siteId,
            draftVersion: version,
            idempotencyKey: _publishKey!,
          );
      if (mounted && result['published_version'] != null) {
        setState(() {
          _state = _BrandingState.published;
          _publishKey = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = strings.text('brandingPublishFailed'));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final accent = _accent ?? context.ownerColors.accent;
    final title = switch (_state) {
      _BrandingState.overview => strings.text('businessBranding'),
      _BrandingState.edit => strings.text('editBrandAssets'),
      _BrandingState.preview => strings.text('previewGuestPortal'),
      _BrandingState.confirm => strings.text('publishBrandingQuestion'),
      _BrandingState.published => strings.text('brandingPublished'),
    };
    return Scaffold(
      appBar: OwnerAppBar(title: title),
      body: SafeArea(
        child: FutureBuilder<(OwnerSite, Map<String, Object?>)>(
          future: _initial,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError || snapshot.data == null) {
              return Center(child: Text(strings.text('brandingLoadFailed')));
            }
            if (_site == null) {
              _site = snapshot.data!.$1;
              _branding = snapshot.data!.$2;
              _logoAssetId = _branding['logo_asset_id']?.toString();
              _displayNameController.text =
                  _branding['welcome_text_en']?.toString() ?? _site!.name;
              final colorHex = _branding['primary_color']
                  ?.toString()
                  .replaceFirst('#', '');
              if (colorHex != null && colorHex.length == 6) {
                _accent = Color(int.parse('FF$colorHex', radix: 16));
              }
            }
            return Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: ListView(
                      children: [
                        ...switch (_state) {
                          _BrandingState.overview => [
                            Text(
                              strings.text('customizeGuestPortalAppearance'),
                            ),
                            const SizedBox(height: 14),
                            _BrandSummary(
                              title: strings.text('brandAssets'),
                              detail:
                                  '${_site!.name} · ${_branding['publication_status'] ?? 'DRAFT'}',
                            ),
                            _BrandSummary(
                              title: strings.text('siteOverride'),
                              detail: strings.text('previewContrastHint'),
                            ),
                          ],
                          _BrandingState.edit => [
                            Text(
                              '${_site!.name} · Draft ${_branding['draft_version'] ?? ''}',
                              style: theme.textTheme.bodySmall,
                            ),
                            const SizedBox(height: 15),
                            Text(
                              strings.text('displayName'),
                              style: theme.textTheme.labelLarge,
                            ),
                            const SizedBox(height: 7),
                            TextField(controller: _displayNameController),
                            const SizedBox(height: 15),
                            Text(
                              strings.text('businessLogo'),
                              style: theme.textTheme.labelLarge,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _logoFilename ??
                                  (_logoAssetId == null
                                      ? strings.text('noLogoSelected')
                                      : strings.text('logoAlreadySaved')),
                              style: theme.textTheme.bodySmall,
                            ),
                            const SizedBox(height: 6),
                            OutlinedButton.icon(
                              onPressed: _busy
                                  ? null
                                  : () => _uploadLogo(strings),
                              icon: const Icon(Icons.upload_file_outlined),
                              label: Text(strings.text('selectLogo')),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              strings.text('accentColor'),
                              style: theme.textTheme.labelLarge,
                            ),
                            Wrap(
                              spacing: 10,
                              children: [
                                for (final color in [
                                  context.ownerColors.accent,
                                  context.ownerColors.chartSecondary,
                                  context.ownerColors.warning,
                                ])
                                  IconButton(
                                    onPressed: () =>
                                        setState(() => _accent = color),
                                    icon: Icon(Icons.circle, color: color),
                                  ),
                              ],
                            ),
                          ],
                          _BrandingState.preview => [
                            Text(
                              '${_displayNameController.text} · ${strings.text('previewOnly')}',
                            ),
                            const SizedBox(height: 18),
                            Card(
                              child: Container(
                                padding: const EdgeInsets.all(18),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(15),
                                  border: Border.all(color: accent),
                                ),
                                child: Column(
                                  children: [
                                    Icon(Icons.wifi_rounded, color: accent),
                                    Text(
                                      _displayNameController.text,
                                      style: theme.textTheme.titleLarge,
                                    ),
                                    const SizedBox(height: 15),
                                    Text(strings.text('buyWifiPass')),
                                    Text(strings.text('useVoucher')),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(strings.text('noTestMessageSent')),
                          ],
                          _BrandingState.confirm => [
                            Text(
                              '${_site!.name} · ${strings.text('guestPortal')}',
                            ),
                            const SizedBox(height: 16),
                            NoticeCard(
                              title: strings.text('changesReady'),
                              message:
                                  (_portalPreview?['branding']
                                          as Map<
                                            String,
                                            Object?
                                          >?)?['welcome_text_en']
                                      ?.toString() ??
                                  strings.text('logoAccentSelectedLocation'),
                              color: theme.colorScheme.primary,
                              surface:
                                  theme.colorScheme.surfaceContainerHighest,
                            ),
                          ],
                          _BrandingState.published => [
                            Text(
                              '${_displayNameController.text} · ${strings.text('guestPortalUpdated')}',
                            ),
                            const SizedBox(height: 14),
                            NoticeCard(
                              title: strings.text('guestPortalUpdated'),
                              message: strings.text('approvedBrandingApplied'),
                              color: context.ownerColors.success,
                              surface: context.ownerColors.successSurface,
                            ),
                          ],
                        },
                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              _error!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.error,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  PrimaryButton(
                    label: _busy
                        ? strings.text('loading')
                        : switch (_state) {
                            _BrandingState.overview => strings.text(
                              'editBrandAssets',
                            ),
                            _BrandingState.edit => strings.text(
                              'saveAndPreview',
                            ),
                            _BrandingState.preview => strings.text(
                              'reviewBrandingChanges',
                            ),
                            _BrandingState.confirm => strings.text(
                              'publishBranding',
                            ),
                            _BrandingState.published => strings.text(
                              'viewPortalPreview',
                            ),
                          },
                    onPressed: _busy
                        ? null
                        : switch (_state) {
                            _BrandingState.overview => () => setState(
                              () => _state = _BrandingState.edit,
                            ),
                            _BrandingState.edit => () => _saveDraft(strings),
                            _BrandingState.preview => () => _preview(strings),
                            _BrandingState.confirm => () => _publish(strings),
                            _BrandingState.published => () => _preview(strings),
                          },
                  ),
                  Center(
                    child: SecondaryTextButton(
                      label: strings.text(
                        _state == _BrandingState.confirm
                            ? 'keepDraft'
                            : 'backToBranding',
                      ),
                      onPressed: () =>
                          setState(() => _state = _BrandingState.edit),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _BrandSummary extends StatelessWidget {
  const _BrandSummary({required this.title, required this.detail});
  final String title;
  final String detail;
  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(title: Text(title), subtitle: Text(detail)),
  );
}
