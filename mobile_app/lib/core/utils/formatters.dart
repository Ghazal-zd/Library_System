import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../l10n/app_localizations.dart';

final NumberFormat _decimal = NumberFormat('#,##0', 'en');

String formatNumber(num value) => _decimal.format(value);

String formatMoney(BuildContext context, num value) {
  return '${formatNumber(value)} ${context.tr('currency')}';
}

String formatDate(BuildContext context, DateTime? date) {
  if (date == null) return '—';
  return DateFormat('d MMM yyyy', context.l10n.languageCode).format(date);
}

String formatShortDate(BuildContext context, DateTime? date) {
  if (date == null) return '—';
  return DateFormat('d/M/yy', context.l10n.languageCode).format(date);
}

String formatDateTime(BuildContext context, DateTime? date) {
  if (date == null) return '—';
  return DateFormat('d MMM yyyy • HH:mm', context.l10n.languageCode).format(date);
}

String formatMonthDay(BuildContext context, DateTime date) {
  return DateFormat('d MMM', context.l10n.languageCode).format(date);
}

String daysLabel(BuildContext context, int days) {
  final abs = days.abs();
  return context.tr('rentalDays', {'count': formatNumber(abs)});
}
