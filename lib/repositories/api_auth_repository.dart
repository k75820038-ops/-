import '../services/api_client.dart';

class ApiAuthRepository {
  static String address = '';

  final _api = ApiClient.instance;

  /// بيرجّع الدور: owner أو employee أو customer
  Future<String> login(String name, String password) async {
    final response = await _api.post(
      '/auth/login',
      data: {'name': name, 'password': password},
    );

    final data = response.data['data'];
    _api.setAuthToken(data['token'] as String);
    address = (data['user']['address'] ?? '').toString();
    return data['user']['role'] as String;
  }
  Future<void> register(Map<String, dynamic> data) =>
      _api.post('/auth/register', data: data);
  Future<void> verifyCode(String phone, String code) => _api.post(
    '/auth/password/verify-code',
    data: {'phone': phone, 'code': code},
  );
  Future<void> verify(String phone, String code, String password) => _api.post(
    '/auth/verify',
    data: {'phone': phone, 'code': code, 'password': password},
  );
  Future<void> forgot(String phone) =>
      _api.post('/auth/password/forgot', data: {'phone': phone});
  Future<void> reset(String phone, String code, String password) =>
      _api.post('/auth/password/reset', data: {
        'phone': phone,
        'code': code,
        'password': password,
        'password_confirmation': password,
      });
}