import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../models/reports.dart';

class BarsChart extends StatelessWidget {
  const BarsChart({super.key, required this.points, this.height = 150});

  final List<SeriesPoint> points;
  final double height;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    if (points.isEmpty) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            '',
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
          ),
        ),
      );
    }

    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _BarsPainter(
          points: points,
          barColor: AppColors.primary,
          gridColor: scheme.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
    );
  }
}

class _BarsPainter extends CustomPainter {
  _BarsPainter({
    required this.points,
    required this.barColor,
    required this.gridColor,
  });

  final List<SeriesPoint> points;
  final Color barColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    const bottomPadding = 6.0;
    final chartHeight = size.height - bottomPadding;

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    // Horizontal guides.
    for (var i = 0; i <= 3; i++) {
      final dy = chartHeight * (i / 3);
      canvas.drawLine(Offset(0, dy), Offset(size.width, dy), gridPaint);
    }

    final maxValue = points.fold<int>(0, (max, point) => point.orders > max ? point.orders : max);
    final max = maxValue <= 0 ? 1 : maxValue;
    final gap = 6.0;
    final barWidth = (size.width - gap * (points.length - 1)) / points.length;

    for (var index = 0; index < points.length; index++) {
      final point = points[index];
      final ratio = point.orders / max;
      final barHeight = ratio <= 0 ? 2.0 : (chartHeight * ratio).clamp(4.0, chartHeight);

      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          index * (barWidth + gap),
          chartHeight - barHeight,
          barWidth,
          barHeight,
        ),
        const Radius.circular(6),
      );

      final paint = Paint()
        ..shader = LinearGradient(
          colors: [barColor, barColor.withValues(alpha: 0.55)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(rect.outerRect);

      canvas.drawRRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _BarsPainter oldDelegate) {
    return oldDelegate.points != points || oldDelegate.barColor != barColor;
  }
}
