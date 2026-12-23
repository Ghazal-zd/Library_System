import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/session_actions.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../providers/favorites_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/notifications_provider.dart';
import '../../providers/reports_provider.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/feedback.dart';
import '../../widgets/stat_card.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  int _borrowerPresetDays = 30;
  DateTimeRange? _borrowerCustomRange;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final auth = context.read<AuthProvider>();
      final reports = context.read<ReportsProvider>();
      if (auth.isManager) {
        if (reports.managerReport == null) reports.loadManager();
      } else {
        if (reports.borrowerReport == null) {
          final range = _currentBorrowerRange();
          reports.loadMine(from: range.start, to: range.end);
        }
      }
    });
  }

  DateTimeRange _currentBorrowerRange() {
    if (_borrowerCustomRange != null) return _borrowerCustomRange!;
    final to = DateTime.now();
    return DateTimeRange(
      start: to.subtract(Duration(days: _borrowerPresetDays - 1)),
      end: to,
    );
  }

  void _setBorrowerPreset(int days) {
    setState(() {
      _borrowerPresetDays = days;
      _borrowerCustomRange = null;
    });
    final range = _currentBorrowerRange();
    context.read<ReportsProvider>().loadMine(from: range.start, to: range.end);
  }

  Future<void> _pickBorrowerRange() async {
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

    setState(() => _borrowerCustomRange = picked);
    context.read<ReportsProvider>().loadMine(from: picked.start, to: picked.end);
  }

  String _borrowerRangeLabel(BuildContext context) {
    if (_borrowerCustomRange != null) {
      return '${formatShortDate(context, _borrowerCustomRange!.start)} - '
          '${formatShortDate(context, _borrowerCustomRange!.end)}';
    }
    return switch (_borrowerPresetDays) {
      7 => context.tr('last7Days'),
      90 => context.tr('last90Days'),
      _ => context.tr('last30Days'),
    };
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final scheme = Theme.of(context).colorScheme;
    final reports = context.watch<ReportsProvider>();
    final favorites = context.watch<FavoritesProvider>();
    final unread = context.watch<NotificationsProvider>().unreadCount;
    final user = auth.user;

    final totals = auth.isManager ? reports.managerReport?.totals : reports.borrowerReport?.totals;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.tr('profile'),
          style: const TextStyle(fontFamily: AppFonts.display, fontWeight: FontWeight.w600, fontSize: 20),
        ),
        actions: const [LanguageToggle(compact: true), SizedBox(width: 6)],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primaryDark, AppColors.primary],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white.withValues(alpha: 0.35), width: 1.5),
                      ),
                      child: Text(
                        _initials(user?.fullName ?? ''),
                        style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.fullName ?? '',
                            style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            user?.phone ?? '',
                            style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              context.tr(auth.isManager ? 'manager' : 'borrower'),
                              style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: context.tr('editProfile'),
                      onPressed: () => _openEditProfile(),
                      icon: const Icon(Icons.edit_outlined, color: Colors.white),
                    ),
                  ],
                ),
                if (!auth.isManager) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _MiniStat(
                        label: context.tr('totalOrders'),
                        value: formatNumber(totals?.orders ?? 0),
                      ),
                      _MiniStat(
                        label: context.tr('activeLoans'),
                        value: formatNumber(totals?.activeLoans ?? 0),
                      ),
                      _MiniStat(
                        label: context.tr('favoritesCount'),
                        value: formatNumber(favorites.count),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (!auth.isManager) ...[
            const SizedBox(height: 18),
            Row(
              children: [
                Text(context.tr('myStats'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                const Spacer(),
                Text(
                  _borrowerRangeLabel(context),
                  style: TextStyle(fontSize: 10.5, color: scheme.onSurfaceVariant),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 38,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _BorrowerRangeChip(
                    label: context.tr('last7Days'),
                    selected: _borrowerCustomRange == null && _borrowerPresetDays == 7,
                    onTap: () => _setBorrowerPreset(7),
                  ),
                  _BorrowerRangeChip(
                    label: context.tr('last30Days'),
                    selected: _borrowerCustomRange == null && _borrowerPresetDays == 30,
                    onTap: () => _setBorrowerPreset(30),
                  ),
                  _BorrowerRangeChip(
                    label: context.tr('last90Days'),
                    selected: _borrowerCustomRange == null && _borrowerPresetDays == 90,
                    onTap: () => _setBorrowerPreset(90),
                  ),
                  _BorrowerRangeChip(
                    label: context.tr('customRange'),
                    selected: _borrowerCustomRange != null,
                    icon: Icons.date_range_outlined,
                    onTap: _pickBorrowerRange,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (totals != null)
              Row(
                children: [
                  Expanded(
                    child: StatCard(
                      icon: Icons.auto_stories_outlined,
                      label: context.tr('borrowedBooks'),
                      value: formatNumber(totals.borrowedBooks),
                      color: AppColors.primary,
                      compact: true,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StatCard(
                      icon: Icons.warning_amber_rounded,
                      label: context.tr('overdueItems'),
                      value: formatNumber(totals.overdueItems),
                      color: AppColors.warning,
                      compact: true,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StatCard(
                      icon: Icons.payments_outlined,
                      label: context.tr('totalSpent'),
                      value: formatMoney(context, totals.totalSpent),
                      color: AppColors.success,
                      compact: true,
                    ),
                  ),
                ],
              )
            else if (reports.error != null)
              Text(
                reports.error!,
                style: TextStyle(fontSize: 11, color: AppColors.danger),
              )
            else
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator()),
              ),
          ],
          const SizedBox(height: 22),
          Text(context.tr('settings'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          if (auth.isManager)
            _SettingsTile(
              icon: Icons.person_add_alt_1_outlined,
              title: context.tr('addManager'),
              subtitle: context.tr('addManagerSubtitle'),
              highlighted: true,
              onTap: _openAddManager,
            ),
          _SettingsTile(
            icon: Icons.notifications_none_rounded,
            title: context.tr('notifications'),
            trailing: unread > 0
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: scheme.primary,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          formatNumber(unread),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(Icons.chevron_right_rounded, size: 20, color: scheme.onSurfaceVariant),
                    ],
                  )
                : null,
            onTap: () => context.push('/notifications'),
          ),
          _SettingsTile(
            icon: Icons.translate_rounded,
            title: context.tr('language'),
            trailing: Text(
              context.tr(context.watch<LocaleProvider>().isArabic ? 'arabic' : 'english'),
              style: TextStyle(fontSize: 12, color: scheme.primary, fontWeight: FontWeight.w700),
            ),
            onTap: _openLanguageDialog,
          ),
          _SettingsTile(
            icon: Icons.lock_outline_rounded,
            title: context.tr('editProfile'),
            onTap: _openEditProfile,
          ),
          _SettingsTile(
            icon: Icons.info_outline_rounded,
            title: context.tr('about'),
            onTap: _showAbout,
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: _confirmLogout,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.danger,
              side: BorderSide(color: AppColors.danger.withValues(alpha: 0.4)),
            ),
            icon: const Icon(Icons.logout_rounded, size: 18),
            label: Text(context.tr('logoutButton')),
          ),
          const SizedBox(height: 14),
          Center(
            child: Text(
              '${context.tr('appVersion')} 1.0.0',
              style: TextStyle(fontSize: 10.5, color: scheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return (parts.first.characters.first + parts[1].characters.first).toUpperCase();
  }

  void _openLanguageDialog() {
    final localeProvider = context.read<LocaleProvider>();

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final active = localeProvider.locale.languageCode;
        return SimpleDialog(
          title: Text(context.tr('language')),
          children: [
            for (final code in ['ar', 'en'])
              SimpleDialogOption(
                onPressed: () {
                  localeProvider.setLocale(code);
                  Navigator.of(dialogContext).pop();
                },
                child: Row(
                  children: [
                    Icon(
                      code == 'ar' ? Icons.abc_rounded : Icons.translate_rounded,
                      size: 19,
                      color: code == active ? Theme.of(context).colorScheme.primary : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        code == 'ar' ? context.tr('arabic') : context.tr('english'),
                        style: TextStyle(
                          fontWeight: code == active ? FontWeight.w700 : FontWeight.w400,
                          color: code == active ? Theme.of(context).colorScheme.primary : null,
                        ),
                      ),
                    ),
                    if (code == active)
                      Icon(Icons.check_rounded, size: 18, color: Theme.of(context).colorScheme.primary),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  void _openAddManager() {
    final auth = context.read<AuthProvider>();
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final passwordController = TextEditingController();
    var obscure = true;
    var busy = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(20, 18, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.outlineVariant,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                      Text(
                        context.tr('addManager'),
                        style: const TextStyle(
                          fontFamily: AppFonts.display,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        context.tr('addManagerSubtitle'),
                        style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: nameController,
                        textCapitalization: TextCapitalization.words,
                        decoration: InputDecoration(
                          labelText: context.tr('fullName'),
                          prefixIcon: const Icon(Icons.badge_outlined),
                        ),
                        validator: (value) =>
                            (value ?? '').trim().length < 3 ? context.tr('fieldRequired') : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          labelText: context.tr('phone'),
                          hintText: context.tr('phoneHint'),
                          prefixIcon: const Icon(Icons.phone_iphone_rounded),
                        ),
                        validator: (value) {
                          final text = (value ?? '').trim();
                          if (!RegExp(r'^\+?[0-9]{7,15}$').hasMatch(text)) {
                            return context.tr('invalidPhone');
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: passwordController,
                        obscureText: obscure,
                        decoration: InputDecoration(
                          labelText: context.tr('password'),
                          hintText: context.tr('passwordHint'),
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                          suffixIcon: IconButton(
                            onPressed: () => setSheetState(() => obscure = !obscure),
                            icon: Icon(obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                          ),
                        ),
                        validator: (value) {
                          if ((value ?? '').length < 6) return context.tr('passwordTooShort');
                          return null;
                        },
                      ),
                      const SizedBox(height: 18),
                      FilledButton.icon(
                        onPressed: busy
                            ? null
                            : () async {
                                if (!formKey.currentState!.validate()) return;
                                setSheetState(() => busy = true);
                                final success = await auth.createManager(
                                  fullName: nameController.text.trim(),
                                  phone: phoneController.text.trim(),
                                  password: passwordController.text,
                                );
                                if (!sheetContext.mounted) return;
                                setSheetState(() => busy = false);
                                if (success) {
                                  Navigator.of(sheetContext).pop();
                                  showAppSnack(context, context.tr('managerAdded'));
                                } else {
                                  showAppSnack(context, auth.error ?? context.tr('somethingWentWrong'), isError: true);
                                }
                              },
                        icon: busy
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.person_add_alt_1_rounded, size: 18),
                        label: Text(context.tr('createManagerAccount')),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _openEditProfile() {
    final auth = context.read<AuthProvider>();
    final user = auth.user;
    if (user == null) return;

    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: user.fullName);
    final phoneController = TextEditingController(text: user.phone);
    final passwordController = TextEditingController();
    var busy = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(20, 18, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.outlineVariant,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    Text(
                      context.tr('editProfile'),
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: nameController,
                      decoration: InputDecoration(labelText: context.tr('fullName')),
                      validator: (value) =>
                          (value ?? '').trim().isEmpty ? context.tr('fieldRequired') : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(labelText: context.tr('phone')),
                      validator: (value) {
                        final text = (value ?? '').trim();
                        if (!RegExp(r'^\+?[0-9]{7,15}$').hasMatch(text)) {
                          return context.tr('invalidPhone');
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: passwordController,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: context.tr('newPassword'),
                        helperText: context.tr('leaveBlankPassword'),
                      ),
                      validator: (value) {
                        if (value != null && value.isNotEmpty && value.length < 6) {
                          return context.tr('passwordTooShort');
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: busy
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              setSheetState(() => busy = true);
                              final success = await auth.updateProfile(
                                fullName: nameController.text.trim(),
                                phone: phoneController.text.trim(),
                                password: passwordController.text,
                              );
                              if (!sheetContext.mounted) return;
                              setSheetState(() => busy = false);
                              if (success) {
                                Navigator.of(sheetContext).pop();
                                showAppSnack(context, context.tr('profileUpdated'));
                              } else {
                                showAppSnack(context, auth.error ?? context.tr('somethingWentWrong'), isError: true);
                              }
                            },
                      child: busy
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : Text(context.tr('save')),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showAbout() {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const AppLogo(size: 44, showName: true),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            Text(context.tr('apiEndpoint'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            SelectableText(
              AppConfig.apiBaseUrl,
              style: TextStyle(fontSize: 11.5, color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            Text(
              '${context.tr('appVersion')}: 1.0.0',
              style: TextStyle(fontSize: 11.5, color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: Text(context.tr('close'))),
        ],
      ),
    );
  }

  void _confirmLogout() {
    confirmLogout(context);
  }
}

class _BorrowerRangeChip extends StatelessWidget {
  const _BorrowerRangeChip({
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
      child: FilterChip(
        label: Text(label, style: const TextStyle(fontSize: 11)),
        avatar: icon == null ? null : Icon(icon, size: 15),
        selected: selected,
        showCheckmark: false,
        onSelected: (_) => onTap(),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.72), fontSize: 9.5),
          ),
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.trailing,
    this.highlighted = false,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final String? subtitle;
  final Widget? trailing;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: highlighted ? scheme.primary.withValues(alpha: 0.07) : scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: highlighted
                ? scheme.primary.withValues(alpha: 0.35)
                : scheme.outlineVariant.withValues(alpha: 0.6),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: highlighted
                        ? scheme.primary.withValues(alpha: 0.14)
                        : scheme.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 20, color: scheme.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: highlighted ? FontWeight.w700 : FontWeight.w600,
                          color: highlighted ? scheme.primary : null,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 10.5, color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // The rounded chevron is direction-aware and mirrors itself in RTL.
                trailing ??
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: highlighted ? scheme.primary : scheme.onSurfaceVariant,
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
