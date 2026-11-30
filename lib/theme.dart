import 'package:flutter/material.dart';

/// Soft, low-glare "Ghibli countryside" palette: mossy forest greens,
/// warm parchment, honey light and cream text instead of stark white.
class Brand {
  static const forest = Color(0xFF4A6A55); // primary — shaded forest
  static const forestDeep = Color(0xFF2F4237); // darkest — text on honey
  static const moss = Color(0xFF7A9A86); // lighter moss / sky-touched green
  static const honey = Color(0xFFE3C27D); // warm accent (replaces bright gold)
  static const cream = Color(0xFFF4ECD8); // text/icons on forest backgrounds
  static const cream70 = Color(0xB3F4ECD8);
  static const cream60 = Color(0x99F4ECD8);
  static const cream54 = Color(0x8AF4ECD8);
  static const cream38 = Color(0x61F4ECD8);
  static const cream30 = Color(0x4DF4ECD8);
  static const cream24 = Color(0x3DF4ECD8);
  static const cream12 = Color(0x1FF4ECD8);
  static const correct = Color(0xFF6A9A6B); // sage
  static const wrong = Color(0xFFC47A64); // terracotta

  static const background = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [moss, forest, Color(0xFF34493E)],
    stops: [0, .5, 1],
  );
}

/// Text/surface colors that change between light and dark mode.
/// Read them with `context.palette`.
@immutable
class Palette extends ThemeExtension<Palette> {
  const Palette({
    required this.ink,
    required this.body,
    required this.muted,
    required this.faint,
    required this.surface,
    required this.tint,
    required this.outline,
    required this.accent,
  });

  /// Headings and primary text.
  final Color ink;

  /// Long-form text such as explanations.
  final Color body;

  /// Secondary text.
  final Color muted;

  /// Captions, timestamps.
  final Color faint;

  /// Card / panel background.
  final Color surface;

  /// Subtle fills: chips, progress tracks, icon backgrounds.
  final Color tint;

  /// Borders.
  final Color outline;

  /// Icons and highlights (forest green in light mode, honey in dark).
  final Color accent;

  static const light = Palette(
    ink: Color(0xFF2E3A30),
    body: Color(0xFF45503F),
    muted: Color(0xFF6C7563),
    faint: Color(0xFF979C88),
    surface: Color(0xFFFBF7EE),
    tint: Color(0xFFE9E3D0),
    outline: Color(0xFFDDD5BF),
    accent: Brand.forest,
  );

  static const dark = Palette(
    ink: Color(0xFFECE5D2),
    body: Color(0xFFD6CFBC),
    muted: Color(0xFFA9A894),
    faint: Color(0xFF807F6E),
    surface: Color(0xFF243028),
    tint: Color(0xFF2F3B32),
    outline: Color(0xFF3B483E),
    accent: Brand.honey,
  );

  @override
  Palette copyWith({
    Color? ink,
    Color? body,
    Color? muted,
    Color? faint,
    Color? surface,
    Color? tint,
    Color? outline,
    Color? accent,
  }) =>
      Palette(
        ink: ink ?? this.ink,
        body: body ?? this.body,
        muted: muted ?? this.muted,
        faint: faint ?? this.faint,
        surface: surface ?? this.surface,
        tint: tint ?? this.tint,
        outline: outline ?? this.outline,
        accent: accent ?? this.accent,
      );

  @override
  Palette lerp(Palette? other, double t) {
    if (other == null) return this;
    return Palette(
      ink: Color.lerp(ink, other.ink, t)!,
      body: Color.lerp(body, other.body, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      faint: Color.lerp(faint, other.faint, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      tint: Color.lerp(tint, other.tint, t)!,
      outline: Color.lerp(outline, other.outline, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
    );
  }
}

extension PaletteContext on BuildContext {
  Palette get palette => Theme.of(this).extension<Palette>() ?? Palette.light;
}

ThemeData buildTheme([Brightness brightness = Brightness.light]) {
  final isDark = brightness == Brightness.dark;
  final palette = isDark ? Palette.dark : Palette.light;
  final scheme = ColorScheme.fromSeed(
    seedColor: Brand.forest,
    primary: isDark ? Brand.honey : Brand.forest,
    secondary: Brand.honey,
    surface: isDark ? const Color(0xFF1E2721) : const Color(0xFFF3EDDF),
    brightness: brightness,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    extensions: [palette],
    scaffoldBackgroundColor: isDark ? const Color(0xFF1A221D) : const Color(0xFFF3EDDF),
    appBarTheme: AppBarTheme(
      backgroundColor: isDark ? Brand.forestDeep : Brand.forest,
      foregroundColor: Brand.cream,
      centerTitle: false,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Brand.honey,
        foregroundColor: Brand.forestDeep,
        minimumSize: const Size.fromHeight(52),
        textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: palette.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      margin: EdgeInsets.zero,
    ),
    dividerTheme: DividerThemeData(color: palette.outline),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Brand.forest : null),
      trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Brand.honey : null),
    ),
  );
}

/// The logo with its black margin trimmed away.
class PadayonLogo extends StatelessWidget {
  const PadayonLogo({super.key, this.size = 120});
  final double size;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(size * .2),
        child: Image.asset('assets/icon.png', width: size, height: size),
      );
}

const acronym =
    'Personalized Assessment and Daily Academic Yield for Ongoing National-Civil service preparation';
