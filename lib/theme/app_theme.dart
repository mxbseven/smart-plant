import 'package:material_ui/material_ui.dart';

/// Шкала отступов. Используются только эти значения.
abstract final class Gap {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
}

/// Радиусы скруглений.
abstract final class Corners {
  static const double card = 12;
  static const double control = 8;
  static const double chip = 999;
}

/// Цвета интерфейса.
abstract final class Palette {
  static const Color accent = Color(0xFF00A878);
  static const Color accentInk = Color(0xFF00785A);
  static const Color accentSoft = Color(0x1F00A878);

  static const Color background = Color(0xFFF4F6F9);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE3E7EC);
  static const Color borderStrong = Color(0xFFD3D9E0);
  static const Color grid = Color(0xFFEDF0F3);

  static const Color ink = Color(0xFF16181D);
  static const Color inkMuted = Color(0xFF5C6470);

  static const Color green = Color(0xFF00785A);
  static const Color greenSoft = Color(0x1F00785A);
  static const Color amber = Color(0xFFB45309);
  static const Color amberSoft = Color(0x1FB45309);
  static const Color orange = Color(0xFFC2410C);
  static const Color orangeSoft = Color(0x1FC2410C);
  static const Color red = Color(0xFFB42318);
  static const Color redSoft = Color(0x1FB42318);
  static const Color blue = Color(0xFF1D4ED8);
  static const Color blueSoft = Color(0x1F1D4ED8);

  static const Color soil = Color(0xFF0E7490);
  static const Color soilSoft = Color(0x1F0E7490);
  static const Color temperature = Color(0xFFB45309);
  static const Color air = Color(0xFF00785A);

  static const Color camera = Color(0xFF14161A);
}

/// Типографика. Насыщенность только 400, 500 и 600.
abstract final class AppText {
  static const TextStyle screenTitle = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: Palette.ink,
    height: 1.25,
  );

  static const TextStyle sectionTitle = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: Palette.ink,
    height: 1.3,
  );

  static const TextStyle body = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: Palette.ink,
    height: 1.45,
  );

  static const TextStyle secondary = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: Palette.inkMuted,
    height: 1.4,
  );

  static const TextStyle caption = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: Palette.inkMuted,
    height: 1.35,
  );

  static const TextStyle figure = TextStyle(
    fontSize: 26,
    fontWeight: FontWeight.w600,
    color: Palette.ink,
    height: 1.1,
  );

  static const TextStyle figureSm = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: Palette.ink,
    height: 1.1,
  );

  static const TextStyle button = TextStyle(
    fontFamily: 'Roboto',
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.2,
  );
}

ThemeData buildTheme() {
  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: Palette.background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: Palette.accent,
      brightness: Brightness.light,
      surface: Palette.surface,
      onSurface: Palette.ink,
    ),
    dividerTheme: const DividerThemeData(
      color: Palette.border,
      thickness: 1,
      space: 1,
    ),
    sliderTheme: SliderThemeData(
      trackHeight: 4,
      activeTrackColor: Palette.accent,
      inactiveTrackColor: Palette.border,
      thumbColor: Palette.accent,
      overlayColor: Palette.accentSoft,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
      overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
      trackShape: const RoundedRectSliderTrackShape(),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: Palette.ink,
      contentTextStyle: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: Colors.white,
        height: 1.35,
      ),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(Corners.control)),
      ),
    ),
  );
}

/// Оформление карточки: светлая поверхность и тонкая рамка, без теней.
BoxDecoration cardDecoration({Color border = Palette.border}) {
  return BoxDecoration(
    color: Palette.surface,
    border: Border.all(color: border),
    borderRadius: BorderRadius.circular(Corners.card),
  );
}
