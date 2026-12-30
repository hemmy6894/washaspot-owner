import 'package:material_ui/material_ui.dart';

@immutable
class OwnerSemanticColors extends ThemeExtension<OwnerSemanticColors> {
  const OwnerSemanticColors({
    required this.accent,
    required this.success,
    required this.successSurface,
    required this.warning,
    required this.warningSurface,
    required this.danger,
    required this.dangerSurface,
    required this.chartSecondary,
    required this.chartTrack,
  });

  final Color accent;
  final Color success;
  final Color successSurface;
  final Color warning;
  final Color warningSurface;
  final Color danger;
  final Color dangerSurface;
  final Color chartSecondary;
  final Color chartTrack;

  @override
  OwnerSemanticColors copyWith({
    Color? accent,
    Color? success,
    Color? successSurface,
    Color? warning,
    Color? warningSurface,
    Color? danger,
    Color? dangerSurface,
    Color? chartSecondary,
    Color? chartTrack,
  }) {
    return OwnerSemanticColors(
      accent: accent ?? this.accent,
      success: success ?? this.success,
      successSurface: successSurface ?? this.successSurface,
      warning: warning ?? this.warning,
      warningSurface: warningSurface ?? this.warningSurface,
      danger: danger ?? this.danger,
      dangerSurface: dangerSurface ?? this.dangerSurface,
      chartSecondary: chartSecondary ?? this.chartSecondary,
      chartTrack: chartTrack ?? this.chartTrack,
    );
  }

  @override
  OwnerSemanticColors lerp(
    ThemeExtension<OwnerSemanticColors>? other,
    double t,
  ) {
    if (other is! OwnerSemanticColors) {
      return this;
    }
    return OwnerSemanticColors(
      accent: Color.lerp(accent, other.accent, t)!,
      success: Color.lerp(success, other.success, t)!,
      successSurface: Color.lerp(successSurface, other.successSurface, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSurface: Color.lerp(warningSurface, other.warningSurface, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerSurface: Color.lerp(dangerSurface, other.dangerSurface, t)!,
      chartSecondary: Color.lerp(chartSecondary, other.chartSecondary, t)!,
      chartTrack: Color.lerp(chartTrack, other.chartTrack, t)!,
    );
  }
}

class WashaSpotTheme {
  static const logoFinish = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xfffcffff),
      Color(0xff88c2ff),
      Color(0xffd2edff),
      Color(0xff639eff),
    ],
  );
  static const logoInk = Color(0xff071944);

  static Widget primaryFinish(
    BuildContext context,
    Set<WidgetState> states,
    Widget? child,
  ) {
    if (states.contains(WidgetState.disabled)) {
      return child ?? const SizedBox.shrink();
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xff659ffb),
            Color(0xff256fee),
            Color(0xff135ee8),
            Color(0xff0a49c8),
          ],
          stops: [0, .08, .53, 1],
        ),
        border: Border.all(color: const Color(0xff347aff), width: .7),
      ),
      child: child,
    );
  }

  static ThemeData light() {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: Color(0xFF135ee8),
      onPrimary: Color(0xFFFFFFFF),
      secondary: Color(0xFF135ee8),
      onSecondary: Color(0xFFFFFFFF),
      error: Color(0xFF8C372F),
      onError: Color(0xFFFFFFFF),
      surface: Color(0xFFFFFFFF),
      onSurface: Color(0xFF09101f),
      surfaceContainerHighest: Color(0xFFe5efff),
      outline: Color(0xFFdbe3ef),
      onSurfaceVariant: Color(0xFF4d5b70),
    );
    return _build(
      scheme,
      const OwnerSemanticColors(
        accent: Color(0xFF135ee8),
        success: Color(0xFF135ee8),
        successSurface: Color(0xFFe5efff),
        warning: Color(0xFF8A4B0B),
        warningSurface: Color(0xFFFFF0D8),
        danger: Color(0xFF8C372F),
        dangerSurface: Color(0xFFFAEBE8),
        chartSecondary: Color(0xFF6c9ae7),
        chartTrack: Color(0xFFe5efff),
      ),
    );
  }

  static ThemeData dark() {
    const scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: Color(0xFF1864ec),
      onPrimary: Color(0xFFffffff),
      secondary: Color(0xFF76baff),
      onSecondary: Color(0xFF06080d),
      error: Color(0xFFFFADA7),
      onError: Color(0xFF3C292C),
      surface: Color(0xFF121721),
      onSurface: Color(0xFFf7f9ff),
      surfaceContainerHighest: Color(0xFF142a4e),
      outline: Color(0xFF293447),
      onSurfaceVariant: Color(0xFFaebbd0),
    );
    return _build(
      scheme,
      const OwnerSemanticColors(
        accent: Color(0xFF76baff),
        success: Color(0xFF76baff),
        successSurface: Color(0xFF142a4e),
        warning: Color(0xFFF5C786),
        warningSurface: Color(0xFF3C2F21),
        danger: Color(0xFFFFADA7),
        dangerSurface: Color(0xFF3C292C),
        chartSecondary: Color(0xFF4b8aff),
        chartTrack: Color(0xFF142a4e),
      ),
    );
  }

  static ThemeData _build(ColorScheme scheme, OwnerSemanticColors semantic) {
    final dark = scheme.brightness == Brightness.dark;
    final textTheme = Typography.material2021(platform: TargetPlatform.android)
        .black
        .apply(
          bodyColor: scheme.onSurface,
          displayColor: scheme.onSurface,
          fontFamily: 'Roboto',
        );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: dark
          ? const Color(0xFF06080d)
          : const Color(0xFFf4f7fc),
      canvasColor: scheme.surface,
      textTheme: textTheme.copyWith(
        bodySmall: textTheme.bodySmall?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        bodyMedium: textTheme.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        labelSmall: textTheme.labelSmall?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        headlineMedium: textTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        titleLarge: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        titleMedium: textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        labelLarge: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
          side: BorderSide(color: scheme.outline),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 17,
        ),
        hintStyle: TextStyle(color: scheme.onSurface.withValues(alpha: .60)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(color: scheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(color: scheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outline,
        thickness: 1,
        space: 1,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: dark
            ? const Color(0xFF142a4e)
            : const Color(0xFFe5efff),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(color: semantic.accent);
          }
          return null;
        }),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 11,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? (dark ? semantic.accent : scheme.primary)
                : scheme.onSurfaceVariant,
          ),
        ),
      ),
      extensions: [semantic],
    );
  }
}

extension OwnerThemeContext on BuildContext {
  OwnerSemanticColors get ownerColors =>
      Theme.of(this).extension<OwnerSemanticColors>()!;
}
