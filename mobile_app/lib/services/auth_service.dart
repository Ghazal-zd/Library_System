import '../core/network/api_client.dart';
import '../models/app_user.dart';

class AuthSession {
  const AuthSession({required this.token, required this.user});

  final String token;
  final AppUser user;
}

class AuthService {
  AuthService(this._client);

  final ApiClient _client;

  Future<AuthSession> register({
    required String fullName,
    required String phone,
    required String password,
    required String role,
  }) async {
    final json = await _client.post('/auth/register', body: {
      'full_name': fullName,
      'phone': phone,
      'password': password,
      'role': role,
    });
    return _sessionFromJson(json);
  }

  Future<AuthSession> login({required String phone, required String password}) async {
    final json = await _client.post('/auth/login', body: {
      'phone': phone,
      'password': password,
    });
    return _sessionFromJson(json);
  }

  Future<AppUser> fetchCurrentUser() async {
    final json = await _client.get('/auth/me');
    return AppUser.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<AppUser> updateProfile({
    String? fullName,
    String? phone,
    String? password,
  }) async {
    final json = await _client.put('/auth/profile', body: {
      'full_name': ?fullName,
      'phone': ?phone,
      if (password != null && password.isNotEmpty) 'password': password,
    });
    return AppUser.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<void> logout() async {
    await _client.post('/auth/logout');
  }

  AuthSession _sessionFromJson(dynamic json) {
    final map = json as Map<String, dynamic>;
    return AuthSession(
      token: map['token'] as String? ?? '',
      user: AppUser.fromJson(map['user'] as Map<String, dynamic>),
    );
  }
}
