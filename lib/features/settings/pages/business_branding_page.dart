import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../app/washaspot_theme.dart';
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
  final _displayNameController = TextEditingController(text: 'Mikocheni Wi-Fi');
  Color? _accent;
  bool _logoSelected = false;

  @override
  void dispose() {
    _displayNameController.dispose();
    super.dispose();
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
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ListView(
                  children: switch (_state) {
                    _BrandingState.overview => [
                      Text(strings.text('customizeGuestPortalAppearance')),
                      const SizedBox(height: 14),
                      _BrandSummary(
                        title: strings.text('brandAssets'),
                        detail: strings.text('businessLogoAccentColor'),
                      ),
                      _BrandSummary(
                        title: strings.text('siteOverride'),
                        detail: strings.text('previewContrastHint'),
                      ),
                    ],
                    _BrandingState.edit => [
                      Text(
                        '${strings.text('siteMikocheni')} · Draft',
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
                      OutlinedButton.icon(
                        onPressed: () => setState(() => _logoSelected = true),
                        icon: Icon(
                          _logoSelected
                              ? Icons.check_circle_outline_rounded
                              : Icons.image_outlined,
                        ),
                        label: Text(
                          strings.text(
                            _logoSelected
                                ? 'logoSelected'
                                : 'chooseReplaceImage',
                          ),
                        ),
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
                              onPressed: () => setState(() => _accent = color),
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
                    ],
                    _BrandingState.confirm => [
                      Text(
                        '${_displayNameController.text} · ${strings.text('guestPortal')}',
                      ),
                      const SizedBox(height: 16),
                      NoticeCard(
                        title: strings.text('changesReady'),
                        message: strings.text('logoAccentSelectedLocation'),
                        color: theme.colorScheme.primary,
                        surface: theme.colorScheme.surfaceContainerHighest,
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
                ),
              ),
              PrimaryButton(
                label: switch (_state) {
                  _BrandingState.overview => strings.text('editBrandAssets'),
                  _BrandingState.edit => strings.text('saveAndPreview'),
                  _BrandingState.preview => strings.text(
                    'reviewBrandingChanges',
                  ),
                  _BrandingState.confirm => strings.text('publishBranding'),
                  _BrandingState.published => strings.text('viewPortalPreview'),
                },
                onPressed: () => setState(
                  () => _state = switch (_state) {
                    _BrandingState.overview => _BrandingState.edit,
                    _BrandingState.edit => _BrandingState.preview,
                    _BrandingState.preview => _BrandingState.confirm,
                    _BrandingState.confirm => _BrandingState.published,
                    _BrandingState.published => _BrandingState.preview,
                  },
                ),
              ),
              Center(
                child: SecondaryTextButton(
                  label: strings.text(
                    _state == _BrandingState.confirm
                        ? 'keepDraft'
                        : 'backToBranding',
                  ),
                  onPressed: () => setState(() => _state = _BrandingState.edit),
                ),
              ),
            ],
          ),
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
