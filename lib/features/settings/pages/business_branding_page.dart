import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../sales/sales_display.dart' show money;
import '../settings_layout.dart';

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
  Future<Uint8List>? logo, selectedLogo;
  bool previewSw = false;
  RecordData original = {};
  RecordData get fields => {
    'display_name': display.text.trim(),
    'welcome_text_en': en.text.trim(),
    'welcome_text_sw': sw.text.trim(),
    'primary_color': color.text.trim().toUpperCase(),
    'logo_asset_id': asset,
  };

  bool get stale =>
      error is OwnerRepositoryException &&
      ((error as OwnerRepositoryException).messageKey == 'stalePreview' ||
          (error as OwnerRepositoryException).apiCode ==
              'BRANDING_DRAFT_CONFLICT');

  void reload() {
    if (busy) return;
    setState(() {
      data = null;
      error = null;
      logoId = null;
      logo = null;
      published = false;
      step = _Step.overview;
    });
  }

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
    color.text = brand['primary_color'] as String? ?? '#135EE8';
    en.text = brand['welcome_text_en'] as String? ?? 'Welcome to Wi-Fi';
    sw.text = brand['welcome_text_sw'] as String? ?? 'Karibu kwenye Wi-Fi';
    filename = null;
    asset = brand['logo_asset_id'] as String?;
    selectedLogo = logo;
    original = fields;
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
    if ((await file.length() ?? 0) > 2 * 1024 * 1024) {
      throw const OwnerRepositoryException('logoTooLarge');
    }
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
    if (!mounted) return;
    asset = r['asset_id'] as String;
    selectedLogo = Future.value(bytes);
    filename = file.name;
  });
  Future<void> preview(
    SettingsLayout u, {
    bool save = false,
    bool? kiswahili,
  }) => run(() async {
    final language = (kiswahili ?? u.sw) ? 'sw' : 'en';
    if (save) {
      if (display.text.trim().isEmpty ||
          en.text.trim().isEmpty ||
          sw.text.trim().isEmpty ||
          !RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(color.text.trim())) {
        throw const OwnerRepositoryException('brandingInput');
      }
      final payload = fields;
      if (brand['draft_version'] == null ||
          payload.entries.any((e) => brand[e.key] != e.value)) {
        final draft = await repo.updateBranding(
          siteId: site,
          body: {
            ...payload,
            'expected_draft_version': brand['draft_version'],
            'expected_published_version': brand['published_version'],
          },
        );
        requireReply(
          draft['site_id'] == site &&
              draft['publication_status'] == 'DRAFT' &&
              draft['draft_version'] is int &&
              (draft['draft_version'] as int) > 0 &&
              payload.entries.every((e) => draft[e.key] == e.value),
        );
        if (!mounted) return;
        setBrand(draft);
        original = payload;
        key = settingsKey();
      }
    }
    final version = brand['publication_status'] == 'PUBLISHED'
        ? 'PUBLISHED'
        : 'DRAFT';
    final r = await repo.previewGuestPortal(
      siteId: site,
      locale: language,
      version: version,
    );
    final result = r['branding'] as RecordData;
    requireReply(
      r['preview_only'] == true &&
          r['locale'] == language &&
          r['site_id'] == site &&
          result['site_id'] == site &&
          result['publication_status'] == version &&
          r['packages'] is List,
    );
    final field = version == 'DRAFT' ? 'draft_version' : 'published_version';
    if (result[field] != brand[field] ||
        fields.keys.any((k) => brand[k] != result[k])) {
      throw const OwnerRepositoryException('stalePreview');
    }
    if (!mounted) return;
    previewSw = language == 'sw';
    setBrand(result);
    plans = (r['packages'] as List)
        .whereType<RecordData>()
        .where((p) => p['site_id'] == site && p['enabled'] == true)
        .toList();
    step = _Step.preview;
  });
  Future<void> publish(SettingsLayout u) async {
    if (busy ||
        stale ||
        !u.canManage ||
        step != _Step.preview ||
        brand['publication_status'] != 'DRAFT' ||
        brand['draft_version'] is! int ||
        !await u.confirm(
          u.l('Publish to $location?', 'Chapisha $location?'),
          u.l(
            'Guests will see version ${brand["draft_version"]} when they sign in.',
            'Wateja wataona toleo la ${brand["draft_version"]} wanapoingia.',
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

  Widget logoView(
    SettingsLayout u,
    Future<Uint8List> source,
    Color tint, {
    bool wide = false,
  }) {
    final missing = Tooltip(
      message: u.l('Logo unavailable', 'Nembo haipatikani'),
      child: Icon(Icons.broken_image_outlined, color: tint, size: 36),
    );
    return SizedBox(
      width: wide ? 152 : 44,
      height: 44,
      child: FutureBuilder<Uint8List>(
        key: ObjectKey(source),
        future: source,
        builder: (_, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return Center(child: CircularProgressIndicator(color: tint));
          }
          if (!snapshot.hasData || snapshot.requireData.isEmpty) return missing;
          return ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.memory(
              snapshot.requireData,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => missing,
            ),
          );
        },
      ),
    );
  }

  Widget colours(SettingsLayout u) => ValueListenableBuilder<TextEditingValue>(
    valueListenable: color,
    builder: (_, value, _) => Wrap(
      spacing: 6,
      children: [
        for (final hex in [
          '#135EE8',
          '#00675E',
          '#1352A0',
          '#713C96',
          '#923551',
          '#273B52',
        ])
          Semantics(
            selected: value.text.toUpperCase() == hex,
            child: IconButton(
              tooltip: hex,
              onPressed: busy ? null : () => color.text = hex,
              icon: CircleAvatar(
                radius: 16,
                backgroundColor: Color(
                  int.parse('FF${hex.substring(1)}', radix: 16),
                ),
                child: value.text.toUpperCase() == hex
                    ? const Icon(Icons.check_rounded, color: white, size: 20)
                    : null,
              ),
            ),
          ),
      ],
    ),
  );

  Widget card(SettingsLayout u) {
    final isSw = step == _Step.preview ? previewSw : u.sw;
    final hex = brand['primary_color'] as String? ?? '';
    final bg = RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(hex)
        ? Color(int.parse('FF${hex.substring(1)}', radix: 16))
        : deep;
    final text = bg.computeLuminance() > .18 ? Colors.black : white;
    final icon = u.disc(Icons.wifi_rounded, fill: foam, tint: deep);
    return u.box(
      u.col([
        u.lane([
          if (logo != null && step == _Step.preview)
            Flexible(child: logoView(u, logo!, text, wide: true))
          else ...[
            if (logo == null) icon else logoView(u, logo!, text),
            u.sp(12),
            Expanded(
              child: u.txt(
                brand['display_name'] as String? ?? u.brand,
                18,
                text,
                heavy,
              ),
            ),
          ],
        ]),
        u.gap(24),
        u.txt(
          brand[isSw ? 'welcome_text_sw' : 'welcome_text_en'] as String? ??
              (isSw ? 'Karibu kwenye Wi-Fi' : 'Welcome to Wi-Fi'),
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
    Future<void> back() async {
      if (busy) return;
      if (step == _Step.edit &&
          fields.entries.any((e) => original[e.key] != e.value)) {
        final discard = await u.confirm(
          u.l('Discard changes?', 'Futa mabadiliko?'),
          u.l(
            'Your latest edits will be lost.',
            'Utapoteza mabadiliko ambayo hujahifadhi.',
          ),
          action: u.l('Discard', 'Futa'),
          icon: Icons.edit_off_outlined,
        );
        if (!discard) return;
      }
      if (!context.mounted) {
        return;
      }
      if (stale) {
        reload();
        return;
      }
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
              'Fill in each field and use a colour like #135EE8.',
              'Jaza kila sehemu na utumie rangi kama #135EE8.',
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
        if (stale)
          u.secondary(
            u.l('Reload branding', 'Pakia upya mwonekano'),
            onPressed: step == _Step.overview ? reload : back,
          ),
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
                  if (selectedLogo != null)
                    u.lane([
                      logoView(u, selectedLogo!, u.muted),
                      u.sp(12),
                      Expanded(
                        child: u.secondary(
                          u.l('Remove logo', 'Ondoa nembo'),
                          onPressed: busy
                              ? null
                              : () => setState(() {
                                  asset = null;
                                  selectedLogo = null;
                                  filename = null;
                                }),
                        ),
                      ),
                    ]),
                  u.tap(
                    u.menu(
                      Icons.image_outlined,
                      asset == null
                          ? u.l('Choose logo', 'Chagua nembo')
                          : u.l('Replace logo', 'Badilisha nembo'),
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
                colours(u),
                u.gap(16),
                u.field(
                  'Welcome message · English',
                  en,
                  limit: 500,
                  enabled: !busy,
                ),
                u.field(
                  'Ujumbe wa ukaribisho · Kiswahili',
                  sw,
                  limit: 500,
                  enabled: !busy,
                ),
              ],
              onBack: back,
              actions: [
                u.primary(
                  u.l('Save draft', 'Hifadhi rasimu'),
                  ic: Icons.save_outlined,
                  loading: busy,
                  onPressed: busy || stale || !u.canManage
                      ? null
                      : () => preview(u, save: true),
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
                u.lane([
                  Expanded(
                    child: u.txt(
                      brand['draft_version'] == null
                          ? (brand['published_version'] == null
                                ? u.preview
                                : u.live)
                          : '${u.draft} · v${brand["draft_version"]}',
                      15,
                      u.muted,
                      bold,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: busy || stale
                        ? null
                        : () => preview(u, kiswahili: !previewSw),
                    icon: const Icon(Icons.language_rounded, size: 18),
                    label: Text(previewSw ? 'English' : 'Kiswahili'),
                  ),
                ]),
                if (busy) const LinearProgressIndicator(),
                u.gap(8),
                card(u),
                u.gap(13),
                u.box(
                  u.col([
                    u.lane([
                      Expanded(
                        child: u.txt(
                          previewSw ? 'Msimbo wa vocha' : 'Voucher code',
                          15,
                          u.ink,
                          bold,
                        ),
                      ),
                      u.ico(Icons.qr_code_scanner_rounded),
                    ]),
                    u.gap(12),
                    u.box(
                      u.txt(previewSw ? 'MFANO123' : 'DEMO1234', 16, u.muted),
                      fill: u.mint,
                      y: 14,
                      shadow: false,
                    ),
                    u.gap(12),
                    IgnorePointer(
                      child: ExcludeSemantics(
                        child: u.primary(
                          previewSw ? 'Unganisha' : 'Connect',
                          arrow: true,
                          onPressed: () {},
                        ),
                      ),
                    ),
                  ]),
                ),
                u.gap(22),
                u.h(previewSw ? 'Vifurushi vya Wi-Fi' : 'Wi-Fi bundles'),
                u.gap(10),
                if (plans.isEmpty)
                  u.txt(previewSw ? 'Hakuna vifurushi' : 'No bundles yet')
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
                                u.txt(
                                  (p['display_title'] ?? p['name'] ?? '—')
                                      .toString(),
                                  15,
                                  u.ink,
                                  bold,
                                ),
                                u.gap(7),
                                u.fit(
                                  u.txt(
                                    p['price_amount'] is num &&
                                            p['currency'] is String
                                        ? money(
                                            p['price_amount'] as num,
                                            p['currency'] as String,
                                          )
                                        : '—',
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
                if (brand['draft_version'] is int &&
                    u.canManage &&
                    !stale &&
                    brand['publication_status'] == 'DRAFT')
                  u.primary(
                    u.publish,
                    ic: Icons.check_rounded,
                    loading: busy,
                    onPressed: busy ? null : () => publish(u),
                  ),
                if (!stale)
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
                if (brand['published_version'] != null)
                  u.detail(u.live, 'v${brand["published_version"]}'),
                if (brand['draft_version'] != null)
                  u.detail(u.draft, 'v$number'),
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
              else if (brand['draft_version'] != null || number == null)
                u.note(
                  Icons.info_outline_rounded,
                  number == null
                      ? u.l('Default guest portal', 'Tovuti ya kawaida')
                      : u.l(
                          'Only you and your team can see the draft.',
                          'Rasimu inaonekana kwako na kwa timu yako pekee.',
                        ),
                ),
              if (busy) const LinearProgressIndicator(),
            ],
            trailing: busy ? null : u.refreshButton(reload),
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
