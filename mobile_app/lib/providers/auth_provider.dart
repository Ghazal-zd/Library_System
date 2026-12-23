import 'package:flutter/foundation.dart';

import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../core/storage/local_storage.dart';
import '../models/app_user.dart';
import '../services/auth_service.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthProvider extends ChangeNotifier {
  AuthProvider({
    required this.apiClient,
    required this.storage,
    required this.authService,
  });

  final ApiClient apiClient;
  final LocalStorage storage;
  final AuthService authService;

  AuthStatus _status = AuthStatus.unknown;
  AppUser? _user;
  bool _busy = false;
  String? _error;
  String? _errorKey;

  AuthStatus get status => _status;
  AppUser? get user => _user;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  bool get isManager => _user?.isManager ?? false;
  bool get isBusy => _busy;
  String? get error => _error;

  /// Localisation key of the current error, when it is a known app message.
  String? get errorKey => _errorKey;

  String get displayName => _user?.fullName ?? '';

  /// Restores the cached session and validates it against the API.
  Future<void> restoreSession() async {
    final token = storage.token;
    final cachedUser = storage.user;

    if (token == null || token.isEmpty) {
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return;
    }

    apiClient.setToken(token);
    _user = cachedUser == null ? null : AppUser.fromJson(cachedUser);
    // Here the code that related with admin access on Web
    // On the web only manager accounts are allowed.
    if (kIsWeb && _user != null && !_user!.isManager) {
      await _clearSession();
      notifyListeners();
      return;
    }
    _status = AuthStatus.authenticated;
    notifyListeners();

    try {
      _user = await authService.me();
      if (kIsWeb && !_user!.isManager) {
        await _clearSession();
        return;
      }
      await storage.saveUser(_user!.toJson());
      _status = AuthStatus.authenticated;
    } on ApiException catch (error) {
      if (error.isUnauthorized) {
        await _clearSession();
      }
      // On a network failure we keep the cached session so the app still opens.
    } finally {
      notifyListeners();
    }
  }

  Future<bool> login({required String phone, required String password}) async {
    return _run(() async {
      final session = await authService.login(phone: phone, password: password);
      if (kIsWeb && !session.user.isManager) {
        // Drop the borrower session right away: the web dashboard is manager only.
        apiClient.setToken(session.token);
        try {
          await authService.logout();
        } catch (_) {
          // The local session is not stored, so the login still fails safely.
        }
        apiClient.setToken(null);
        _errorKey = 'managersOnlyWeb';
        throw const FormatException('manager only');
      }
      await _applySession(session);
    });
  }

  Future<bool> register({
    required String fullName,
    required String phone,
    required String password,
    required String role,
  }) async {
    return _run(() async {
      final session = await authService.register(
        fullName: fullName,
        phone: phone,
        password: password,
        role: role,
      );
      await _applySession(session);
    });
  }

  /// Creates a manager account. The current admin session stays active.
  Future<bool> createManager({
    required String fullName,
    required String phone,
    required String password,
  }) async {
    return _run(() async {
      await authService.createManager(
        fullName: fullName,
        phone: phone,
        password: password,
      );
    });
  }

  Future<bool> updateProfile({
    String? fullName,
    String? phone,
    String? password,
  }) async {
    return _run(() async {
      _user = await authService.updateProfile(
        fullName: fullName,
        phone: phone,
        password: password,
      );
      await storage.saveUser(_user!.toJson());
    });
  }

  Future<void> logout() async {
    try {
      await authService.logout();
    } catch (_) {
      // The local session is cleared even if the API call fails.
    }
    await _clearSession();
    notifyListeners();
  }

  Future<bool> _run(Future<void> Function() action) async {
    _busy = true;
    _error = null;
    _errorKey = null;
    notifyListeners();

    try {
      await action();
      return true;
    } on ApiException catch (error) {
      _error = error.message;
      return false;
    } catch (_) {
      if (_errorKey == null) _error = 'Unexpected error, please try again.';
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> _applySession(AuthSession session) async {
    apiClient.setToken(session.token);
    await storage.saveToken(session.token);
    await storage.saveUser(session.user.toJson());
    _user = session.user;
    _status = AuthStatus.authenticated;
  }

  Future<void> _clearSession() async {
    apiClient.setToken(null);
    await storage.saveToken(null);
    await storage.saveUser(null);
    _user = null;
    _status = AuthStatus.unauthenticated;
  }
}
