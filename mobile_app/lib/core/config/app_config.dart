import 'package:flutter/foundation.dart';

/// Central place for values that differ between environments.
///
/// Override the API location when running the app with:
/// `flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8000/api`
class AppConfig {
  const AppConfig._();

  static const String _apiFromEnv = String.fromEnvironment('API_BASE_URL');

  /// Android emulators reach the host machine through 10.0.2.2, every other
  /// target can use localhost directly.
  static String get apiBaseUrl {
    if (_apiFromEnv.isNotEmpty) return _apiFromEnv;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api';
    }
    return 'http://127.0.0.1:8000/api';
  }

  /// Length of a rental when the borrower does not pick a due date.
  static const int defaultRentalDays = 7;

  static const int maxCopiesPerOrder = 20;
}
