import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Карточка: светлая поверхность, тонкая рамка, без тени.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Gap.lg),
    this.border,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? border;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: cardDecoration(border: border),
      child: child,
    );
  }
}

/// Заголовок экрана.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Gap.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(child: Text(title, style: AppText.screenTitle)),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Заголовок секции внутри экрана.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Gap.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Text(
              title,
              style: AppText.sectionTitle.copyWith(color: Palette.onBg),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

ButtonStyle primaryButtonStyle() {
  return FilledButton.styleFrom(
    backgroundColor: Palette.accent,
    foregroundColor: Palette.onAccent,
    padding: const EdgeInsets.symmetric(horizontal: Gap.lg, vertical: Gap.md),
    textStyle: AppText.button,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Corners.control),
    ),
  );
}

ButtonStyle secondaryButtonStyle() {
  return OutlinedButton.styleFrom(
    foregroundColor: Palette.ink,
    side: BorderSide(color: Palette.borderStrong),
    padding: const EdgeInsets.symmetric(horizontal: Gap.lg, vertical: Gap.md),
    textStyle: AppText.button,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Corners.control),
    ),
  );
}
