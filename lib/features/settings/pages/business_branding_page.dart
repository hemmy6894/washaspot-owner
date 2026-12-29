import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../settings_layout.dart';

import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

class BusinessBrandingPage extends StatefulWidget {
  const BusinessBrandingPage({super.key});
  @override
  State<BusinessBrandingPage> createState() => _Locations();
}

class _Locations extends State<BusinessBrandingPage> {
  Future<List<OwnerSite>>? sites;
  String? selected;
  @override
  Widget build(BuildContext context) {
    final u = SettingsLayout(context);
    return u.load(
      u.branding,
      sites ??= context.read<SiteRepository>().fetchSites(),
      () => setState(() {
        sites = null;
      }),
      (list) {
        if (list.isEmpty) {
          return u.page(u.branding, [
            u.note(
              Icons.place_outlined,
              u.l('Add a location first.', 'Ongeza eneo kwanza.'),
            ),
          ]);
        }
        final site = list.firstWhere(
          (s) => s.siteId == selected,
          orElse: () => list.first,
        );
        return _Brand(
          key: ValueKey(site.siteId),
          site: site,
          selector: u.dropdown(u.l('Location', 'Eneo'), site.siteId, {
            for (final s in list) s.siteId: s.name,
          }, (id) => setState(() => selected = id)),
        );
      },
    );
  }
}

class _Brand extends StatefulWidget {
  const _Brand({super.key, required this.site, required this.selector});
  final OwnerSite site;
  final Widget selector;
  @override
  State<_Brand> createState() => _BrandState();
}

enum _Step { overview, edit, preview }

class _BrandState extends State<_Brand> {
  String get site => widget.site.siteId;
  String get location => widget.site.name;
  late final repo = context.read<OwnerSettingsRepository>();
  Future<RecordData>? data;
  final display = TextEditingController(),
      color = TextEditingController(),
      en = TextEditingController(),
      sw = TextEditingController();
  RecordData brand = {};
  List<RecordData> plans = [];
  _Step step = _Step.overview;
  bool busy = false, published = false;
  Object? error;
  String key = settingsKey();
  String? filename, asset, logoId;
  Future<Uint8List>? logo;
  void setBrand(RecordData value) {
    brand = value;
    final next = value['logo_asset_id'] as String?;
    if (next != logoId) {
      logoId = next;
      logo = next == null
          ? null
          : repo
                .fetchBrandingLogo(site, next)
                .catchError((Object _) => Uint8List(0));
    }
  }

  Future<RecordData> load() async {
    final response = await repo.fetchBranding(site);
    requireReply(response['site_id'] == site);
    if (mounted) setBrand(response);
    return response;
  }

  @override
  void dispose() {
    for (final c in [display, color, en, sw]) {
      c.dispose();
    }
    super.dispose();
  }

  void edit(SettingsLayout u) {
    if (busy) return;
    display.text = brand['display_name'] as String? ?? u.brand;
    color.text = brand['primary_color'] as String? ?? '#00675E';
    en.text = brand['welcome_text_en'] as String? ?? 'Welcome to Wi-Fi';
    sw.text = brand['welcome_text_sw'] as String? ?? 'Karibu kwenye Wi-Fi';
    filename = null;
    asset = brand['logo_asset_id'] as String?;
    setState(() {
      step = _Step.edit;
      published = false;
      error = null;
    });
  }

  Future<void> run(Future<void> Function() task) async {
    if (busy) return;
    setState(() {
      error = null;
      busy = true;
    });
    try {
      await task();
    } catch (e) {
      error = e;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> upload() => run(() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['png', 'jpg', 'jpeg', 'webp'],
    );
    if (file == null || !mounted) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    if (bytes.isEmpty || bytes.length > 2 * 1024 * 1024) {
      throw const OwnerRepositoryException('logoTooLarge');
    }
    final r = await repo.uploadBrandingAsset(
      siteId: site,
      filename: file.name,
      bytes: bytes,
    );
    requireReply(r['asset_id'] is String && r['status'] == 'UPLOADED');
    asset = r['asset_id'] as String;
    filename = file.name;
  });
  Future<void> preview(SettingsLayout u, {bool save = false}) => run(() async {
    if (save) {
      if (display.text.trim().isEmpty ||
          en.text.trim().isEmpty ||
          sw.text.trim().isEmpty ||
          !RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(color.text.trim())) {
        throw const OwnerRepositoryException('brandingInput');
      }
      final payload = {
        'display_name': display.text.trim(),
        'welcome_text_en': en.text.trim(),
        'welcome_text_sw': sw.text.trim(),
        'primary_color': color.text.trim().toUpperCase(),
        'logo_asset_id': asset,
      };
      if (brand['draft_version'] == null ||
          payload.entries.any((e) => brand[e.key] != e.value)) {
        final draft = await repo.updateBranding(siteId: site, body: payload);
        requireReply(
          draft['site_id'] == site &&
              draft['publication_status'] == 'DRAFT' &&
              draft['draft_version'] is int,
        );
        if (!mounted) return;
        setBrand(draft);
        key = settingsKey();
      }
    }
    final version = brand['publication_status'] == 'PUBLISHED'
        ? 'PUBLISHED'
        : 'DRAFT';
    final r = await repo.previewGuestPortal(
      siteId: site,
      locale: u.sw ? 'sw' : 'en',
      version: version,
    );
    final result = r['branding'] as RecordData;
    requireReply(
      r['preview_only'] == true &&
          r['site_id'] == site &&
          result['site_id'] == site &&
          result['publication_status'] == version &&
          r['packages'] is List,
    );
    final field = version == 'DRAFT' ? 'draft_version' : 'published_version';
    if (result[field] != brand[field]) {
      throw const OwnerRepositoryException('stalePreview');
    }
    if (!mounted) return;
    setBrand(result);
    plans = (r['packages'] as List)
        .whereType<RecordData>()
        .where((p) => p['site_id'] == site && p['enabled'] == true)
        .toList();
    step = _Step.preview;
  });
  Future<void> publish(SettingsLayout u) async {
    if (busy ||
        !await u.confirm(
          u.l('Publish to $location?', 'Chapisha $location?'),
          u.l(
            'Guests will see this design when they sign in.',
            'Wateja wataona mwonekano huu wanapoingia.',
          ),
          icon: Icons.palette_outlined,
        ) ||
        !mounted) {
      return;
    }
    await run(() async {
      final number = brand['draft_version'] as int;
      final result = await repo.publishBranding(
        siteId: site,
        draftVersion: number,
        idempotencyKey: key,
      );
      requireReply(
        result['site_id'] == site &&
            result['publication_status'] == 'PUBLISHED' &&
            result['published_version'] == number &&
            result['draft_version'] == null,
      );
      if (!mounted) return;
      setBrand({...brand, ...result});
      step = _Step.overview;
      published = true;
    });
  }

  Widget card(SettingsLayout u) {
    final hex = brand['primary_color'] as String? ?? '';
    final bg = RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(hex)
        ? Color(int.parse('FF${hex.substring(1)}', radix: 16))
        : deep;
    final text = bg.computeLuminance() > .18 ? Colors.black : white;
    final icon = u.disc(Icons.wifi_rounded, fill: foam, tint: deep);
    return u.box(
      u.col([
        u.lane([
          if (logo == null)
            icon
          else
            FutureBuilder<Uint8List>(
              future: logo,
              builder: (_, s) => s.hasData && s.requireData.isNotEmpty
                  ? Image.memory(
                      s.requireData,
                      width: 44,
                      height: 44,
                      errorBuilder: (_, _, _) => icon,
                    )
                  : icon,
            ),
          u.sp(12),
          Expanded(
            child: u.txt(
              brand['display_name'] as String? ?? u.brand,
              18,
              text,
              heavy,
            ),
          ),
        ]),
        u.gap(24),
        u.txt(
          brand[u.sw ? 'welcome_text_sw' : 'welcome_text_en'] as String? ??
              u.headline,
          24,
          text,
          heavy,
        ),
        u.gap(5),
        u.fit(
          u.txt(
            [
              location,
              widget.site.guestWifiName,
            ].whereType<String>().join(' · '),
            14,
            text,
          ),
        ),
      ]),
      fill: bg,
    );
  }

  @override
  Widget build(BuildContext context) {
    final u = SettingsLayout(context);
    final editLabel = u.l('Edit branding', 'Hariri mwonekano');
    void back() {
      if (busy) return;
      if (step == _Step.overview) {
        Navigator.pop(context);
      } else {
        setState(() {
          step = _Step.overview;
          error = null;
        });
      }
    }

    final warning = <Widget>[
      if (error != null) ...[
        switch (error is OwnerRepositoryException
            ? (error as OwnerRepositoryException).messageKey
            : null) {
          'brandingInput' => u.note(
            Icons.info_outline,
            u.l(
              'Fill in each field and use a colour like #00675E.',
              'Jaza kila sehemu na utumie rangi kama #00675E.',
            ),
            warn: true,
          ),
          'logoTooLarge' => u.note(
            Icons.info_outline,
            u.l('Choose an image up to 2 MB.', 'Chagua picha isiyozidi MB 2.'),
            warn: true,
          ),
          'stalePreview' => u.note(
            Icons.info_outline,
            u.l(
              'The draft changed. Reopen branding.',
              'Rasimu imebadilika. Fungua tena.',
            ),
            warn: true,
          ),
          _ => u.warning(error),
        },
        u.gap(14),
      ],
    ];
    return PopScope(
      canPop: !busy && step == _Step.overview,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && !busy) back();
      },
      child: u.load(
        u.branding,
        data ??= load(),
        () => setState(() {
          data = null;
        }),
        (_) {
          if (step == _Step.edit) {
            return u.page(
              editLabel,
              [
                ...warning,
                u.lane([
                  u.ico(Icons.place_outlined),
                  u.sp(6),
                  Expanded(child: u.txt(location, 15, u.muted)),
                ]),
                u.gap(22),
                u.group([
                  u.tap(
                    u.menu(
                      Icons.image_outlined,
                      u.l('Choose logo', 'Chagua nembo'),
                      sub: filename ?? 'PNG, JPEG, WebP · 2 MB',
                    ),
                    busy ? null : upload,
                  ),
                ]),
                u.gap(22),
                u.field(
                  u.l('Display name', 'Jina la kuonyesha'),
                  display,
                  limit: 120,
                  enabled: !busy,
                ),
                u.field(
                  u.l('Brand colour', 'Rangi ya biashara'),
                  color,
                  icon: Icons.palette_outlined,
                  enabled: !busy,
                ),
                u.field(
                  u.l('Welcome message', 'Ujumbe wa ukaribisho'),
                  u.sw ? sw : en,
                  limit: 500,
                  enabled: !busy,
                ),
                ExpansionTile(
                  title: u.txt(u.sw ? 'English' : 'Kiswahili'),
                  children: [
                    u.field(
                      u.sw ? 'Welcome message' : 'Ujumbe wa ukaribisho',
                      u.sw ? en : sw,
                      enabled: !busy,
                      limit: 500,
                    ),
                  ],
                ),
              ],
              onBack: back,
              actions: [
                u.primary(
                  u.l('Save draft', 'Hifadhi rasimu'),
                  ic: Icons.save_outlined,
                  loading: busy,
                  onPressed: busy ? null : () => preview(u, save: true),
                ),
                u.secondary(u.cancel, onPressed: busy ? null : back),
              ],
            );
          }
          if (step == _Step.preview) {
            return u.page(
              u.l('Portal preview', 'Hakiki tovuti'),
              [
                ...warning,
                card(u),
                u.gap(13),
                u.box(
                  u.col([
                    u.lane([
                      Expanded(
                        child: u.txt(
                          u.l('Voucher code', 'Msimbo wa vocha'),
                          15,
                          u.ink,
                          bold,
                        ),
                      ),
                      u.ico(Icons.qr_code_scanner_rounded),
                    ]),
                    u.gap(12),
                    u.box(
                      u.txt('MFANO123', 16, u.muted),
                      fill: u.mint,
                      y: 14,
                      shadow: false,
                    ),
                    u.gap(12),
                    IgnorePointer(
                      child: ExcludeSemantics(
                        child: u.primary(
                          u.l('Connect', 'Unganisha'),
                          arrow: true,
                          onPressed: () {},
                        ),
                      ),
                    ),
                  ]),
                ),
                u.gap(22),
                u.h(u.l('Wi-Fi bundles', 'Vifurushi vya Wi-Fi')),
                u.gap(10),
                if (plans.isEmpty)
                  u.txt(u.empty)
                else
                  LayoutBuilder(
                    builder: (_, c) => Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (final p in plans)
                          SizedBox(
                            width: (c.maxWidth - 10) / 2,
                            child: u.box(
                              u.col([
                                u.txt(p['name'] as String, 15, u.ink, bold),
                                u.gap(7),
                                u.fit(
                                  u.txt(
                                    '${p["currency"]} ${p["price_amount"]}',
                                    17,
                                    u.accent,
                                    heavy,
                                  ),
                                ),
                              ]),
                              x: 14,
                              y: 14,
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
              onBack: back,
              actions: [
                if (brand['draft_version'] is int && u.canManage)
                  u.primary(
                    u.publish,
                    ic: Icons.check_rounded,
                    loading: busy,
                    onPressed: busy ? null : () => publish(u),
                  ),
                u.secondary(
                  u.canManage && brand['draft_version'] != null
                      ? u.l('Edit draft', 'Hariri rasimu')
                      : u.branding,
                  onPressed: busy
                      ? null
                      : u.canManage && brand['draft_version'] != null
                      ? () => edit(u)
                      : back,
                ),
              ],
            );
          }
          final number = brand['draft_version'] ?? brand['published_version'];
          return u.page(
            u.branding,
            [
              ...warning,
              IgnorePointer(ignoring: busy, child: widget.selector),
              card(u),
              u.gap(18),
              u.group([
                u.detail(
                  u.l('Business', 'Biashara'),
                  brand['display_name'] as String? ?? u.brand,
                ),
                u.detail(
                  u.l('Brand colour', 'Rangi ya biashara'),
                  brand['primary_color'] as String? ?? '—',
                ),
                u.detail(u.version, number == null ? '—' : 'v$number'),
              ]),
              u.gap(17),
              if (published)
                u.banner(
                  Icons.check_rounded,
                  u.l('Branding published', 'Mwonekano umechapishwa'),
                  u.l(
                    'Visible to new guests in $location.',
                    'Wateja wapya $location wataona mabadiliko.',
                  ),
                )
              else
                u.note(
                  Icons.check_circle_outline_rounded,
                  u.status(brand['publication_status'] as String?),
                ),
              if (busy) const LinearProgressIndicator(),
            ],
            actions: [
              if (u.canManage)
                u.primary(
                  editLabel,
                  ic: Icons.palette_outlined,
                  onPressed: busy ? null : () => edit(u),
                ),
              u.secondary(u.preview, onPressed: busy ? null : () => preview(u)),
            ],
          );
        },
      ),
    );
  }
}
