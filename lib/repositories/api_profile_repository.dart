import '../models/user_profile.dart';
import '../services/api_client.dart';
import 'profile_repository.dart';

class ApiProfileRepository implements ProfileRepository {
  final _api = ApiClient.instance;

  UserProfile _parse(dynamic data) => UserProfile(
    id: '${data['id']}',
    fullName: '${data['name']}',
    phoneNumber: '${data['phone']}',
  );

  @override
  Future<UserProfile> fetchProfile() async {
    final response = await _api.get('/home/profile');
    return _parse(response.data['data']);
  }

  @override
  Future<UserProfile> updateProfile(UserProfile profile) async {
    final current = await fetchProfile();
    // تغيير الرقم بدو رمز تأكيد، منعمله بخطوة لحاله
    if (profile.phoneNumber.trim() != current.phoneNumber) {
      throw UnsupportedError('Phone change needs verification');
    }

    final response = await _api.put(
      '/home/profile',
      data: {'name': profile.fullName.trim()},
    );
    return _parse(response.data['data']);
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _api.put('/home/profile/password', data: {
      'current_password': currentPassword,
      'password': newPassword,
      'password_confirmation': newPassword,
    });
  }

  Future<void> requestPhoneChange(String phone, String password) => _api.post(
    '/home/profile/phone',
    data: {'phone': phone, 'password': password},
  );

  Future<void> confirmPhoneChange(String code) =>
      _api.post('/home/profile/phone/verify', data: {'code': code});

  @override
  Future<void> logout() async {
    await _api.post('/auth/logout');
    _api.clearAuthToken();
  }
}