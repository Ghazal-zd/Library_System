import 'package:flutter/material.dart';

import '../core/storage/local_storage.dart';

class LocaleProvider extends ChangeNotifier {
  LocaleProvider(this._storage) {
    final saved = _storage.localeCode;
    _locale = Locale(saved == 'en' ? 'en' : 'ar');
  }

  final LocalStorage _storage;

  late Locale _locale;

  Locale get locale => _locale;

  bool get isArabic => _locale.languageCode == 'ar';

  TextDirection get direction => isArabic ? TextDirection.rtl : TextDirection.ltr;

  Future<void> toggle() => setLocale(isArabic ? 'en' : 'ar');

  Future<void> setLocale(String languageCode) async {
    if (_locale.languageCode == languageCode) return;
    _locale = Locale(languageCode);
    await _storage.saveLocale(languageCode);
    notifyListeners();
  }
}
