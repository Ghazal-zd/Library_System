import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/status_helpers.dart';
import '../../l10n/app_localizations.dart';
import '../../models/borrow_order.dart';
import '../../providers/reports_provider.dart';
import '../../widgets/bars_chart.dart';
import '../../widgets/error_view.dart';
import '../../widgets/stat_card.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  int _presetDays = 30;
  DateTimeRange? _customRange;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ReportsProvider>().loadManagerReport();
    });
  }

  void _loadPreset(int days) {
    final to = DateTime.now();
    final from = to.subtract(Duration(days: days - 1));
    setState(() {
      _presetDays = days;
      _customRange = null;
    });
    context.read<ReportsProvider>().loadManagerReport(from: from, to: to);
  }

  Future<void> _pickCustomRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 2),
      lastDate: now,
      initialDateRange: DateTimeRange(
        start: now.subtract(const Duration(days: 29)),
        end: now,
      ),
    );

    if (picked == null || !mounted) return;

    final provider = context.read<ReportsProvider>();
    setState(() {
      _customRange = picked;
      _presetDays = 0;
    });
    provider.loadManagerReport(from: picked.start, to: picked.end);
  }

  Future<void> _refresh() {
    if (_customRange != null) {
      return context.read<ReportsProvider>().loadManagerReport(from: _customRange!.start, to: _customRange!.end);
    }
    final to = DateTime.now();
    return context.read<ReportsProvider>().loadManagerReport(
      from: to.subtract(Duration(days: _presetDays - 1)),
      to: to,
    );
  }

  String _rangeLabel(BuildContext context) {
    if (_customRange != null) {
      return '${formatShortDate(context, _customRange!.start)} - ${formatShortDate(context, _customRange!.end)}';
    }
    return switch (_presetDays) {
      7 => context.tr('last7Days'),
      90 => context.tr('last90Days'),
      _ => context.tr('last30Days'),
    };
  }

  @override
  Widget build(BuildContext context) {
    final reports = context.watch<ReportsProvider>();
    final report = reports.managerReport;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('reports'), style: const TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(onPressed: _refresh, icon: const Icon(Icons.refresh_rounded), tooltip: context.tr('retry')),
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            SizedBox(
              height: 42,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _RangeChip(
                    label: context.tr('last7Days'),
                    selected: _presetDays == 7,
                    onTap: () => _loadPreset(7),
                  ),
                  _RangeChip(
                    label: context.tr('last30Days'),
                    selected: _presetDays == 30,
                    onTap: () => _loadPreset(30),
                  ),
                  _RangeChip(
                    label: context.tr('last90Days'),
                    selected: _presetDays == 90,
                    onTap: () => _loadPreset(90),
                  ),
                  _RangeChip(
                    label: context.tr('customRange'),
                    selected: _customRange != null,
                    icon: Icons.date_range_outlined,
                    onTap: _pickCustomRange,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _rangeLabel(context),
              style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 14),
            if (reports.isLoading && report == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 80),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (reports.error != null && report == null)
              SizedBox(
                height: 320,
                child: ErrorView(message: reports.error!, onRetry: _refresh),
              )
            else if (report != null) ...[
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                mainAxisExtent: 144,
                children: [
                  StatCard(
                    icon: Icons.receipt_long_outlined,
                    label: context.tr('totalOrders'),
                    value: formatNumber(report.totals.orders),
                    color: AppColors.primary,
                  ),
                  StatCard(
                    icon: Icons.auto_stories_outlined,
                    label: context.tr('borrowedBooks'),
                    value: formatNumber(report.totals.borrowedBooks),
                    color: AppColors.info,
                  ),
                  StatCard(
                    icon: Icons.payments_outlined,
                    label: context.tr('totalRevenue'),
                    value: formatMoney(context, report.totals.revenue),
                    color: AppColors.success,
                  ),
                  StatCard(
                    icon: Icons.warning_amber_rounded,
                    label: context.tr('overdueLoans'),
                    value: formatNumber(report.totals.overdueItems),
                    color: AppColors.danger,
                  ),
                ],
              ),
              const SizedBox(height: 22),
              _Panel(
                title: context.tr('borrowActivity'),
                child: report.series.isEmpty
                    ? _EmptyPanelText(text: context.tr('noReportData'))
                    : Column(
                        children: [
                          BarsChart(points: report.series),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Text(
                                formatMonthDay(context, report.series.first.date),
                                style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant),
                              ),
                              const Spacer(),
                              Text(
                                formatMonthDay(context, report.series.last.date),
                                style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ],
                      ),
              ),
              const SizedBox(height: 14),
              _Panel(
                title: context.tr('ordersByStatus'),
                child: Column(
                  children: [
                    for (final status in OrderStatus.values)
                      _StatusBar(
                        label: orderStatusLabel(context, status),
                        color: orderStatusColor(status),
                        count: report.ordersByStatus[status.apiValue] ?? 0,
                        max: report.ordersByStatus.values.fold<int>(
                          1,
                          (max, value) => value > max ? value : max,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _Panel(
                title: context.tr('topBooks'),
                child: report.topBooks.isEmpty
                    ? _EmptyPanelText(text: context.tr('noReportData'))
                    : Column(
                        children: [
                          for (var index = 0; index < report.topBooks.length; index++)
                            _TopBookRow(
                              rank: index + 1,
                              title: report.topBooks[index].title,
                              author: report.topBooks[index].author,
                              count: report.topBooks[index].timesBorrowed,
                            ),
                        ],
                      ),
              ),
              const SizedBox(height: 14),
              _Panel(
                title: context.tr('totalTitles'),
                child: Row(
                  children: [
                    Expanded(
                      child: _MiniMetric(
                        label: context.tr('totalTitles'),
                        value: formatNumber(report.titles),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MiniMetric(
                        label: context.tr('totalCopies'),
                        value: formatNumber(report.copiesAvailable),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MiniMetric(
                        label: context.tr('lowStockShort'),
                        value: formatNumber(report.lowStock.length),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RangeChip extends StatelessWidget {
  const _RangeChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: ChoiceChip(
        avatar: icon == null ? null : Icon(icon, size: 14),
        label: Text(label, style: const TextStyle(fontSize: 11)),
        selected: selected,
        onSelected: (_) => onTap(),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _StatusBar extends StatelessWidget {
  const _StatusBar({
    required this.label,
    required this.color,
    required this.count,
    required this.max,
  });

  final String label;
  final Color color;
  final int count;
  final int max;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          SizedBox(
            width: 92,
            child: Text(label, style: const TextStyle(fontSize: 11)),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: max == 0 ? 0 : count / max,
                minHeight: 8,
                backgroundColor: color.withValues(alpha: 0.1),
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 30,
            child: Text(
              formatNumber(count),
              textAlign: TextAlign.end,
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopBookRow extends StatelessWidget {
  const _TopBookRow({
    required this.rank,
    required this.title,
    required this.author,
    required this.count,
  });

  final int rank;
  final String title;
  final String author;
  final int count;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.secondary.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Text(
              '$rank',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: AppColors.secondary),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
                Text(
                  author,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            context.tr('orderCopies', {'count': formatNumber(count)}),
            style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.primary),
          ),
        ],
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  const _MiniMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.045),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(value, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: AppColors.primary)),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 9.5, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _EmptyPanelText extends StatelessWidget {
  const _EmptyPanelText({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 70,
      child: Center(
        child: Text(
          text,
          style: TextStyle(fontSize: 11.5, color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      ),
    );
  }
}
