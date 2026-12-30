import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/app_strings.dart';
import '../../app/washaspot_theme.dart';

import 'auth_skyline.dart';

class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    required this.content,
    this.caption,
    this.compact = false,
    this.status,
  });
  final String title;
  final String? caption;
  final List<Widget> content;
  final bool compact;
  final IconData? status;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), colors = t.colorScheme;
    final dark = t.brightness == Brightness.dark;
    final s = AppStrings.of(context);
    final mq = MediaQuery.of(context);
    final maxPanel = math.min(480.0, mq.size.width);
    final h = (compact ? maxPanel * .55 : maxPanel * .645).clamp(140.0, 285.0);
    final space = compact ? 18.0 : 25.0;
    final accent = colors.secondary;
    final border = OutlineInputBorder(
      borderSide: BorderSide(color: colors.outline),
      borderRadius: BorderRadius.circular(14),
    );
    final themed = t.copyWith(
      visualDensity: VisualDensity.standard,
      textTheme: t.textTheme.copyWith(
        labelLarge: t.textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w600,
          letterSpacing: 0,
          fontSize: 14,
        ),
      ),
      inputDecorationTheme: t.inputDecorationTheme.copyWith(
        filled: true,
        fillColor: dark ? const Color(0xff101522) : const Color(0xfff9fbff),
        prefixIconColor: colors.onSurfaceVariant,
        suffixIconColor: colors.onSurfaceVariant,
        contentPadding: EdgeInsets.fromLTRB(
          14,
          compact ? 14 : 17,
          14,
          compact ? 14 : 17,
        ),
        hintStyle: t.textTheme.bodyLarge?.copyWith(
          color: dark ? const Color(0xff889db9) : const Color(0xff69788d),
          fontSize: 15,
          letterSpacing: 0,
        ),
        enabledBorder: border,
        border: border,
        focusedBorder: border.copyWith(
          borderSide: BorderSide(color: accent, width: 1.6),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accent,
          textStyle: t.textTheme.labelLarge?.copyWith(
            fontSize: 14.3,
            fontWeight: FontWeight.w700,
            letterSpacing: 0,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundBuilder: WashaSpotTheme.primaryFinish,
          disabledBackgroundColor: colors.surfaceContainerHighest,
          disabledForegroundColor: colors.onSurfaceVariant,
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
          textStyle: t.textTheme.titleMedium?.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: 0,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      ),
    );
    return Scaffold(
      body: Align(
        alignment: Alignment.topCenter,
        child: SizedBox(
          width: maxPanel,
          child: SingleChildScrollView(
            padding: EdgeInsets.only(bottom: mq.padding.bottom + 18),
            child: Stack(
              children: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: h + mq.padding.top,
                  child: CustomPaint(painter: AuthSkyline(dark)),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    24,
                    mq.padding.top + (compact ? 18 : 32),
                    14,
                    0,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 39,
                        height: 39,
                        decoration: BoxDecoration(
                          gradient: WashaSpotTheme.logoFinish,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Icon(
                          Icons.wifi_rounded,
                          color: WashaSpotTheme.logoInk,
                          size: 25,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          s.text('brand'),
                          style: t.textTheme.titleLarge?.copyWith(
                            fontSize: 22,
                            letterSpacing: -.7,
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    h * .857 + mq.padding.top,
                    16,
                    0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          color: colors.surface,
                          boxShadow: [
                            BoxShadow(
                              blurRadius: 27,
                              offset: const Offset(0, 8),
                              color: const Color(0xff041334)
                                  .withAlpha(dark ? 68 : 19),
                            ),
                          ],
                        ),
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            maxPanel < 355 ? 17 : 22,
                            space,
                            maxPanel < 355 ? 17 : 22,
                            compact ? 12 : 21,
                          ),
                          child: Theme(
                            data: themed,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (status != null) ...[
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Container(
                                      width: 48,
                                      height: 48,
                                      decoration: BoxDecoration(
                                        color: colors.surfaceContainerHighest,
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      child: Icon(
                                        status,
                                        color: accent,
                                        size: 26,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                ],
                                Semantics(
                                  header: true,
                                  child: Text(
                                    title,
                                    style: t.textTheme.headlineMedium?.copyWith(
                                      fontSize: compact ? 25 : 28,
                                      fontWeight: FontWeight.w800,
                                      height: 1.2,
                                      letterSpacing: -.9,
                                    ),
                                  ),
                                ),
                                if (caption != null) ...[
                                  const SizedBox(height: 7),
                                  Text(
                                    caption!,
                                    style: t.textTheme.bodyMedium?.copyWith(
                                      letterSpacing: 0,
                                      fontSize: 15,
                                      height: 1.42,
                                    ),
                                  ),
                                ],
                                SizedBox(height: compact ? 16 : 24),
                                ...content,
                              ],
                            ),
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
      ),
    );
  }
}

class AuthAction extends StatelessWidget {
  const AuthAction({
    super.key,
    required this.label,
    required this.onPressed,
    this.enabled = true,
    this.isLoading = false,
    this.icon = Icons.arrow_forward_rounded,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool enabled, isLoading;
  final IconData icon;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: FilledButton(
      onPressed: enabled && !isLoading ? onPressed : null,
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 54),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
      child: isLoading
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(child: Text(label, textAlign: TextAlign.center)),
                const SizedBox(width: 10),
                Icon(icon, size: 19),
              ],
            ),
    ),
  );
}

Widget authFieldLabel(BuildContext context, String label) => Padding(
  padding: const EdgeInsets.only(bottom: 7),
  child: Text(
    label,
    style: Theme.of(context).textTheme.labelLarge
        ?.copyWith(fontWeight: FontWeight.w600, fontSize: 14, letterSpacing: 0),
  ),
);
Widget backToSignIn(BuildContext context, VoidCallback onPressed) => Padding(
  padding: const EdgeInsets.only(top: 8),
  child: TextButton.icon(
    onPressed: onPressed,
    icon: const Icon(Icons.arrow_back_rounded, size: 18),
    label: Text(AppStrings.of(context).text('backToSignIn')),
  ),
);
