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

/// Оформление приложения. Переключается в настройках.
enum AppThemeStyle {
  /// Светлое: белый фон, белые карточки, зелёный акцент.
  light,

  /// Полностью чёрное: фон и карточки чёрные, текст светлый.
  black,
}

/// Цвета интерфейса. Значения зависят от текущего [Palette.style]
/// и подменяются через [Palette.apply], поэтому не константные.
abstract final class Palette {
  static AppThemeStyle style = AppThemeStyle.light;

  static Color accent = const Color(0xFF00785A);
  static Color accentInk = const Color(0xFF005C46);
  static Color accentSoft = const Color(0x1F00785A);

  /// Плотная заливка выбранного чипа поверх карточки.
  static Color accentTint = const Color(0xFFD9E6DD);

  /// Текст на кнопке с акцентной заливкой.
  static Color onAccent = const Color(0xFFFFFFFF);

  /// Фон и текст всплывающего уведомления.
  static Color snackBg = const Color(0xFF26292F);
  static Color snackInk = const Color(0xFFF4F6F9);

  /// Чёрный фон экрана.
  static Color background = const Color(0xFF0B0C0E);

  /// Карточки.
  static Color surface = const Color(0xFFF7F5EF);
  static Color border = const Color(0xFFE5E2DA);
  static Color borderStrong = const Color(0xFFD4D0C6);
  static Color grid = const Color(0xFFECEAE3);

  /// Текст внутри карточек.
  static Color ink = const Color(0xFF16181D);
  static Color inkMuted = const Color(0xFF5C6470);

  /// Текст прямо на чёрном фоне.
  static Color onBg = const Color(0xFFF0F2F5);
  static Color onBgMuted = const Color(0xFFA7AEB9);

  static Color green = const Color(0xFF00785A);
  static Color greenSoft = const Color(0x1F00785A);
  static Color amber = const Color(0xFFB45309);
  static Color amberSoft = const Color(0x1FB45309);
  static Color orange = const Color(0xFFC2410C);
  static Color orangeSoft = const Color(0x1FC2410C);
  static Color red = const Color(0xFFB42318);
  static Color redSoft = const Color(0x1FB42318);
  static Color blue = const Color(0xFF1D4ED8);
  static Color blueSoft = const Color(0x1F1D4ED8);

  static Color soil = const Color(0xFF0E7490);
  static Color temperature = const Color(0xFFEA580C);
  static Color air = const Color(0xFF1D4ED8);

  static Color camera = const Color(0xFF14161A);

  /// Переключает палитру на выбранное оформление.
  static void apply(AppThemeStyle value) {
    style = value;
    switch (value) {
      case AppThemeStyle.light:
        accent = const Color(0xFF00785A);
        accentInk = const Color(0xFF005C46);
        accentSoft = const Color(0x1F00785A);
        accentTint = const Color(0xFFD9E6DD);
        onAccent = const Color(0xFFFFFFFF);
        snackBg = const Color(0xFF26292F);
        snackInk = const Color(0xFFF4F6F9);
        background = const Color(0xFFF4F7F5);
        surface = const Color(0xFFFFFFFF);
        border = const Color(0xFFE2E8E5);
        borderStrong = const Color(0xFFCBD5D1);
        grid = const Color(0xFFEDF2F0);
        ink = const Color(0xFF16181D);
        inkMuted = const Color(0xFF5C6470);
        onBg = const Color(0xFF16181D);
        onBgMuted = const Color(0xFF5C6470);
        green = const Color(0xFF00785A);
        greenSoft = const Color(0x1F00785A);
        amber = const Color(0xFFB45309);
        amberSoft = const Color(0x1FB45309);
        orange = const Color(0xFFC2410C);
        orangeSoft = const Color(0x1FC2410C);
        red = const Color(0xFFB42318);
        redSoft = const Color(0x1FB42318);
        blue = const Color(0xFF1D4ED8);
        blueSoft = const Color(0x1F1D4ED8);
        soil = const Color(0xFF0E7490);
        temperature = const Color(0xFFEA580C);
        air = const Color(0xFF1D4ED8);
        camera = const Color(0xFF14161A);
      case AppThemeStyle.black:
        accent = const Color(0xFF34D399);
        accentInk = const Color(0xFF6EE7B7);
        accentSoft = const Color(0x3334D399);
        accentTint = const Color(0xFF1C3B33);
        onAccent = const Color(0xFF052E22);
        snackBg = const Color(0xFF26292F);
        snackInk = const Color(0xFFF4F6F9);
        background = const Color(0xFF000000);
        surface = const Color(0xFF121417);
        border = const Color(0xFF26292F);
        borderStrong = const Color(0xFF363B44);
        grid = const Color(0xFF1B1E23);
        ink = const Color(0xFFF0F2F5);
        inkMuted = const Color(0xFF9BA3AF);
        onBg = const Color(0xFFF0F2F5);
        onBgMuted = const Color(0xFFA7AEB9);
        green = const Color(0xFF34D399);
        greenSoft = const Color(0x3334D399);
        amber = const Color(0xFFFBBF24);
        amberSoft = const Color(0x33FBBF24);
        orange = const Color(0xFFFB923C);
        orangeSoft = const Color(0x33FB923C);
        red = const Color(0xFFF87171);
        redSoft = const Color(0x33F87171);
        blue = const Color(0xFF60A5FA);
        blueSoft = const Color(0x3360A5FA);
        soil = const Color(0xFF22D3EE);
        temperature = const Color(0xFFFB923C);
        air = const Color(0xFF60A5FA);
        camera = const Color(0xFF0E0F12);
    }
  }
}

/// Типографика. Насыщенность только 400, 500 и 600.
/// Стили читают цвета из [Palette] при каждом обращении,
/// поэтому переключение темы обновляет и текст.
abstract final class AppText {
  /// Заголовок экрана: всегда на чёрном фоне.
  static TextStyle get screenTitle => TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: Palette.onBg,
        height: 1.25,
      );

  static TextStyle get sectionTitle => TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: Palette.ink,
        height: 1.3,
      );

  static TextStyle get body => TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: Palette.ink,
        height: 1.45,
      );

  static TextStyle get secondary => TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        color: Palette.inkMuted,
        height: 1.4,
      );

  static TextStyle get caption => TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: Palette.inkMuted,
        height: 1.35,
      );

  static TextStyle get figure => TextStyle(
        fontSize: 26,
        fontWeight: FontWeight.w600,
        color: Palette.ink,
        height: 1.1,
      );

  static TextStyle get figureSm => TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: Palette.ink,
        height: 1.1,
      );

  static TextStyle get button => const TextStyle(
        fontFamily: 'Roboto',
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.2,
      );
}

ThemeData buildTheme() {
  final dark = Palette.style == AppThemeStyle.black;
  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: Palette.background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: Palette.accent,
      brightness: dark ? Brightness.dark : Brightness.light,
      surface: Palette.surface,
      onSurface: Palette.ink,
    ),
    dividerTheme: DividerThemeData(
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
    snackBarTheme: SnackBarThemeData(
      backgroundColor: Palette.snackBg,
      contentTextStyle: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: Palette.snackInk,
        height: 1.35,
      ),
      behavior: SnackBarBehavior.floating,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(Corners.control)),
      ),
    ),
  );
}

/// Оформление карточки: поверхность и тонкая рамка, без теней.
BoxDecoration cardDecoration({Color? border}) {
  return BoxDecoration(
    color: Palette.surface,
    border: Border.all(color: border ?? Palette.border),
    borderRadius: BorderRadius.circular(Corners.card),
  );
}
