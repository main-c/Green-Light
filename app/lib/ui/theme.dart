import 'package:flutter/material.dart';

/// Green Light brand colours, taken from Ontario roads.
class AppColors {
  static const asphalt = Color(0xFF2B2D42); // the road
  static const yellow = Color(0xFFFFC72C); // road markings, warning signs
  static const yellowDeep = Color(0xFFC99600); // shadow under yellow buttons
  static const green = Color(0xFF00704A); // Ontario guide signs
  static const red = Color(0xFFD7263D); // stop sign
  static const blue = Color(0xFF1E5AA8); // service signs
  static const orange = Color(0xFFE07A00); // construction signs
  static const pole = Color(0xFF8A8B9C);

  // mascot lamps (bright)
  static const lampRed = Color(0xFFFF4757);
  static const lampYellow = Color(0xFFFFC72C);
  static const lampGreen = Color(0xFF2EE58F);
  static const lampOff = Color(0xFF4A4C66);

  // mode accents (fills)
  static const learn = green;
  static const exam = red;
  static const timed = yellow;
  static const signs = orange;
  static const rules = blue;
  static const primary = asphalt;
}

/// Colours that change between the light and dark ambiances.
@immutable
class RoadPalette extends ThemeExtension<RoadPalette> {
  final Color bg, card, text, muted, border, road, pill, track;
  final Color success, danger, warning; // readable as text on [card]
  final Color dailyBorder;

  const RoadPalette({
    required this.bg,
    required this.card,
    required this.text,
    required this.muted,
    required this.border,
    required this.road,
    required this.pill,
    required this.track,
    required this.success,
    required this.danger,
    required this.warning,
    required this.dailyBorder,
  });

  static const light = RoadPalette(
    bg: Color(0xFFF6F4EC),
    card: Color(0xFFFFFFFF),
    text: Color(0xFF1F2033),
    muted: Color(0xFF5F6075),
    border: Color(0xFFE7E4D8),
    road: AppColors.asphalt,
    pill: Color(0xFFFFF1C7),
    track: Color(0xFFECEAE0),
    success: AppColors.green,
    danger: AppColors.red,
    warning: Color(0xFF9A6700),
    dailyBorder: AppColors.asphalt,
  );

  static const dark = RoadPalette(
    bg: Color(0xFF15161F),
    card: Color(0xFF23253A),
    text: Color(0xFFF4F3EE),
    muted: Color(0xFFA9AABD),
    border: Color(0xFF34364F),
    road: Color(0xFF3A3C56),
    pill: Color(0xFF2E3048),
    track: Color(0xFF34364F),
    success: AppColors.lampGreen,
    danger: Color(0xFFFF5A6A),
    warning: AppColors.yellow,
    dailyBorder: AppColors.yellow,
  );

  @override
  RoadPalette copyWith() => this;

  @override
  RoadPalette lerp(RoadPalette? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return RoadPalette(
      bg: l(bg, other.bg),
      card: l(card, other.card),
      text: l(text, other.text),
      muted: l(muted, other.muted),
      border: l(border, other.border),
      road: l(road, other.road),
      pill: l(pill, other.pill),
      track: l(track, other.track),
      success: l(success, other.success),
      danger: l(danger, other.danger),
      warning: l(warning, other.warning),
      dailyBorder: l(dailyBorder, other.dailyBorder),
    );
  }
}

extension RoadPaletteX on BuildContext {
  RoadPalette get pal {
    final theme = Theme.of(this);
    return theme.extension<RoadPalette>() ??
        (theme.brightness == Brightness.dark
            ? RoadPalette.dark
            : RoadPalette.light);
  }
}

const _font = 'Overpass';

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final p = dark ? RoadPalette.dark : RoadPalette.light;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: AppColors.yellow,
        brightness: brightness,
      ).copyWith(
        primary: dark ? AppColors.yellow : AppColors.asphalt,
        onPrimary: dark ? AppColors.asphalt : Colors.white,
        secondary: AppColors.green,
        error: p.danger,
        surface: p.card,
        onSurface: p.text,
      );
  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: _font,
  );
  return base.copyWith(
    scaffoldBackgroundColor: p.bg,
    hintColor: p.muted,
    dividerColor: p.border,
    extensions: [p],
    cardTheme: CardThemeData(
      elevation: 0,
      color: p.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: p.border, width: 2),
      ),
      margin: EdgeInsets.zero,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(
          fontFamily: _font,
          fontSize: 17,
          fontWeight: FontWeight.w900,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(54),
        foregroundColor: p.text,
        side: BorderSide(color: p.border, width: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(
          fontFamily: _font,
          fontSize: 16,
          fontWeight: FontWeight.w800,
        ),
      ),
    ),
    appBarTheme: const AppBarTheme(
      centerTitle: false,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: p.card,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.yellow,
      height: 72,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          color: s.contains(WidgetState.selected) ? AppColors.asphalt : p.muted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontFamily: _font,
          fontSize: 12,
          fontWeight: s.contains(WidgetState.selected)
              ? FontWeight.w900
              : FontWeight.w700,
          color: s.contains(WidgetState.selected) ? p.text : p.muted,
        ),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.yellow : p.card,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.asphalt : p.text,
        ),
        side: WidgetStatePropertyAll(BorderSide(color: p.border, width: 2)),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(fontFamily: _font, fontWeight: FontWeight.w800),
        ),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? AppColors.asphalt : null,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? AppColors.yellow : null,
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      selectedColor: AppColors.yellow,
      backgroundColor: p.card,
      side: BorderSide(color: p.border, width: 1.5),
      labelStyle: TextStyle(
        fontFamily: _font,
        fontWeight: FontWeight.w800,
        color: p.text,
      ),
      secondaryLabelStyle: const TextStyle(
        fontFamily: _font,
        fontWeight: FontWeight.w800,
        color: AppColors.asphalt,
      ),
      checkmarkColor: AppColors.asphalt,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.card,
      surfaceTintColor: Colors.transparent,
    ),
    textTheme: base.textTheme.apply(
      fontFamily: _font,
      bodyColor: p.text,
      displayColor: p.text,
    ),
  );
}
