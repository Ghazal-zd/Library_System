import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../l10n/app_localizations.dart';
import '../models/book.dart';

/// A generated cover used because the catalogue does not store cover images.
class BookCover extends StatelessWidget {
  const BookCover({
    super.key,
    required this.book,
    this.width,
    this.height,
    this.borderRadius = 18,
    this.showAuthor = true,
    this.showTitle = true,
  });

  final Book book;
  final double? width;
  final double? height;
  final double borderRadius;
  final bool showAuthor;
  final bool showTitle;

  @override
  Widget build(BuildContext context) {
    final paletteIndex = book.title.codeUnits.fold<int>(0, (sum, unit) => sum + unit) %
        AppColors.coverGradients.length;
    final gradient = AppColors.coverGradients[paletteIndex];

    return Container(
      width: width,
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          colors: gradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.maxHeight.isFinite
              ? constraints.maxHeight
              : (constraints.maxWidth.isFinite ? constraints.maxWidth : 180);
          final compact = size < 120;
          final padding = compact ? 7.0 : (size < 170 ? 10.0 : 14.0);
          final titleSize = compact ? 10.0 : (size < 170 ? 12.0 : 16.0);
          final titleLines = compact ? 2 : 3;

          return Stack(
            fit: StackFit.expand,
            children: [
              Positioned(
                top: compact ? -8 : -18,
                right: compact ? -8 : -18,
                child: Icon(
                  Icons.menu_book_rounded,
                  size: compact ? 46 : 110,
                  color: Colors.white.withValues(alpha: 0.09),
                ),
              ),
              // Jalees watermark on every book cover.
              Positioned.fill(
                child: IgnorePointer(
                  child: Center(
                    child: Transform.rotate(
                      angle: -0.35,
                      child: Text(
                        context.tr('appName'),
                        style: TextStyle(
                          fontFamily: AppFonts.display,
                          fontSize: ((constraints.maxWidth.isFinite ? constraints.maxWidth : size) * 0.28)
                              .clamp(13.0, 42.0),
                          fontWeight: FontWeight.w700,
                          color: Colors.white.withValues(alpha: 0.2),
                          letterSpacing: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(padding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: compact ? 5 : 8,
                          vertical: compact ? 1.5 : 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          book.categoryName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: compact ? 7.5 : 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    if (showTitle)
                      Flexible(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.end,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                book.title,
                                maxLines: titleLines,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: titleSize,
                                  height: 1.25,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            if (showAuthor && !compact) ...[
                              const SizedBox(height: 4),
                              Text(
                                book.author,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.82),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
