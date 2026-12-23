import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../l10n/app_localizations.dart';
import '../providers/locale_provider.dart';

class LanguageToggle extends StatelessWidget {
  const LanguageToggle({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();

    return TextButton.icon(
      onPressed: locale.toggle,
      icon: const Icon(Icons.translate_rounded, size: 18),
      label: Text(compact ? context.tr('changeLangShort') : context.tr(locale.isArabic ? 'english' : 'arabic')),
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primary,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}

/// Jalees logo.
///
/// Shows the app icon by default. With [showName] it shows the horizontal
/// Jalees logo (wordmark + icon) from the brand assets. Set [onDark] when the
/// logo sits on a dark forest-green surface.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 56, this.showName = false, this.onDark = false});

  final double size;
  final bool showName;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    if (showName) {
      final asset = onDark
          ? 'assets/brand/jalees-logo-horizontal-on-dark.png'
          : 'assets/brand/jalees-logo-horizontal.png';
      return Image.asset(
        asset,
        height: size,
        fit: BoxFit.contain,
        semanticLabel: context.tr('appName'),
      );
    }

    return Image.asset(
      'assets/brand/jalees-icon.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      semanticLabel: context.tr('appName'),
    );
  }
}

/// Brand lockup used on the login and register pages: the brand icon with the
/// localised app name (جليس / Jalees) and the tagline.
class BrandHeader extends StatelessWidget {
  const BrandHeader({super.key, this.iconSize = 60});

  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppLogo(size: iconSize),
        const SizedBox(width: 14),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              context.tr('appName'),
              style: const TextStyle(
                fontFamily: AppFonts.display,
                fontSize: 32,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
                height: 1.15,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              context.tr('appTagline'),
              style: const TextStyle(
                fontFamily: AppFonts.body,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Subtle brand decoration (mint and turquoise circles) for the auth pages.
class BrandBackdrop extends StatelessWidget {
  const BrandBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: [
          PositionedDirectional(
            top: -70,
            end: -60,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.mint.withValues(alpha: 0.22),
              ),
            ),
          ),
          PositionedDirectional(
            top: 30,
            start: -50,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary.withValues(alpha: 0.07),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
