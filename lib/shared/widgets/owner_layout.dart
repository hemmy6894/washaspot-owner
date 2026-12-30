import 'package:material_ui/material_ui.dart';
import 'package:washaspot_owner/app/washaspot_theme.dart';
import 'package:washaspot_owner/features/auth/auth_skyline.dart';

import '../../app/app_strings.dart';

const white = Colors.white, foam = Color(0xffdcecff), deep = Color(0xff071944);
const bold = FontWeight.w700, heavy = FontWeight.w800, reg = FontWeight.w400;

/// Presentation shared by the dashboard and billing screens.
class OwnerLayout {
  OwnerLayout(this.context);
  final BuildContext context;
  ThemeData get t => Theme.of(context);
  ColorScheme get c => t.colorScheme;
  OwnerSemanticColors get v => context.ownerColors;
  bool get dark => t.brightness == Brightness.dark;
  AppStrings get strings => AppStrings.of(context);
  bool get sw => strings.locale.languageCode == 'sw';
  String l(String en, String kis) => sw ? kis : en;
  Color get ink => c.onSurface;
  Color get muted => c.onSurfaceVariant;
  Color get accent => c.secondary;
  Color get surface => c.surface;
  Color get mint => c.surfaceContainerHighest;
  Color get border => c.outline;

  Widget gap(double h) => SizedBox(height: h);
  Widget sp(double w) => SizedBox(width: w);
  Widget txt(
    String s, [
    double size = 15,
    Color? color,
    FontWeight weight = FontWeight.w500,
    TextAlign align = TextAlign.start,
  ]) => Text(
    s,
    textAlign: align,
    style: TextStyle(
      fontSize: size,
      fontWeight: weight,
      height: 1.29,
      letterSpacing: size < 17
          ? 0
          : size < 23
          ? -.4
          : -.9,
      color: color ?? ink,
    ),
  );
  Widget fit(Widget w) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: w,
  );
  Widget line() =>
      Divider(height: 1, thickness: 1, color: border.withAlpha(190));
  Widget lane(
    List<Widget> cells, {
    CrossAxisAlignment align = CrossAxisAlignment.center,
  }) => Row(crossAxisAlignment: align, children: cells);
  Widget col(
    List<Widget> cells, {
    CrossAxisAlignment align = CrossAxisAlignment.stretch,
  }) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: align,
    children: cells,
  );
  Widget pad(Widget child, [double x = 18, double y = 0]) => Padding(
    padding: EdgeInsets.symmetric(horizontal: x, vertical: y),
    child: child,
  );
  Widget ico(IconData i, [double d = 20, Color? color]) =>
      Icon(i, size: d, color: color ?? accent);
  Widget disc(
    IconData i, {
    double d = 40,
    Color? tint,
    Color? fill,
    double r = 13,
  }) => Container(
    width: d,
    height: d,
    decoration: BoxDecoration(
      color: fill ?? mint,
      gradient: fill == foam ? WashaSpotTheme.logoFinish : null,
      borderRadius: BorderRadius.circular(r),
    ),
    child: ico(i, d == 31 ? 19 : d * .53, tint),
  );
  Widget box(
    Widget w, {
    double x = 18,
    double y = 18,
    double r = 20,
    Color? fill,
    bool shadow = true,
    Color? stroke,
  }) => Container(
    decoration: BoxDecoration(
      color: fill ?? surface,
      border: Border.all(
        color:
            stroke ??
            (fill != null ? Colors.transparent : border.withAlpha(173)),
      ),
      borderRadius: BorderRadius.circular(r),
      boxShadow: shadow
          ? [
              BoxShadow(
                color: const Color(0xff051d49).withAlpha(dark ? 29 : 10),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ]
          : null,
    ),
    padding: EdgeInsets.symmetric(horizontal: x, vertical: y),
    child: w,
  );

  Widget primary(
    String s, {
    required VoidCallback? onPressed,
    IconData? ic,
    bool arrow = false,
    bool loading = false,
  }) => FilledButton(
    onPressed: loading ? null : onPressed,
    style: FilledButton.styleFrom(
      backgroundBuilder: WashaSpotTheme.primaryFinish,
      visualDensity: VisualDensity.standard,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      minimumSize: const Size(0, 53),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      backgroundColor: c.primary,
      disabledBackgroundColor: c.primary,
      foregroundColor: c.onPrimary,
    ),
    child: loading
        ? const SizedBox.square(
            dimension: 22,
            child: CircularProgressIndicator(strokeWidth: 2, color: white),
          )
        : Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (ic != null) ...[ico(ic, 21, c.onPrimary), sp(10)],
              Flexible(child: fit(txt(s, 16, c.onPrimary, bold))),
              if (arrow) ...[
                sp(12),
                ico(Icons.arrow_forward_rounded, 20, c.onPrimary),
              ],
            ],
          ),
  );
  Widget secondary(String s, {required VoidCallback? onPressed}) => TextButton(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      visualDensity: VisualDensity.standard,
      minimumSize: const Size(0, 48),
    ),
    child: txt(
      s,
      15,
      onPressed == null ? muted : accent,
      bold,
      TextAlign.center,
    ),
  );
  Widget badge(String s, {int type = 0, bool hero = false}) {
    final tint = hero
        ? deep
        : type == 0
        ? v.success
        : type == 2
        ? v.danger
        : v.warning;
    return box(
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: tint, shape: BoxShape.circle),
          ),
          sp(6),
          txt(s, 13, tint, bold),
        ],
      ),
      x: 10,
      y: 5,
      r: 20,
      fill: hero
          ? foam
          : type == 0
          ? v.successSurface
          : type == 2
          ? v.dangerSurface
          : v.warningSurface,
      shadow: false,
    );
  }

  Widget panorama({double h = 208}) => SizedBox(
    height: h,
    child: Stack(
      fit: StackFit.expand,
      children: [
        CustomPaint(painter: AuthSkyline(dark)),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color(dark ? 0xff050912 : 0xff081942),
                Color(dark ? 0xd0082258 : 0xc00b2e76),
                const Color(0x00003986),
              ],
              stops: const [0, .37, .70],
            ),
          ),
        ),
      ],
    ),
  );

  Widget page(
    String title,
    List<Widget> body, {
    List<Widget> actions = const [],
    VoidCallback? onBack,
    Widget? trailing,
  }) => Scaffold(
    body: SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          gap(20.5),
          pad(
            lane([
              BackButton(onPressed: onBack, color: ink),
              sp(4),
              Expanded(child: fit(txt(title, 24, ink, heavy))),
              ?trailing,
            ]),
            8,
          ),
          gap(20.5),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              children: [...body, gap(18)],
            ),
          ),
          if (actions.isNotEmpty) pad(col(actions)),
          gap(25),
        ],
      ),
    ),
  );
  Widget detail(String a, String b, {bool strong = false}) => pad(
    lane([
      Expanded(child: txt(a, 14, muted)),
      sp(8),
      Expanded(
        child: Align(
          alignment: Alignment.centerRight,
          child: fit(txt(b, strong ? 17 : 15, ink, bold)),
        ),
      ),
    ]),
    0,
    15,
  );
  Widget info(IconData ic, String label, String desc, {bool link = false}) =>
      box(
        lane([
          disc(ic, d: 42),
          sp(14),
          Expanded(
            child: col([
              txt(label, 16, ink, bold),
              gap(4),
              txt(desc, 14, muted, reg),
            ]),
          ),
          if (link) ...[sp(4), ico(Icons.chevron_right_rounded, 22)],
        ]),
        x: 16,
        y: 17,
      );
}
