  import 'package:dio/dio.dart';

 class ApiClient {
  ApiClient._();

  static final ApiClient instance = ApiClient._();

  // Replace this URL when the backend is ready.
  static const String baseUrl = 'https://75uqiw936q.sharedwithexpose.com/api';

  late final Dio dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 20),
      sendTimeout: const Duration(seconds: 30),
      headers: {'Accept': 'application/json'},
    ),
  );

  void setAuthToken(String token) {
    dio.options.headers['Authorization'] = 'Bearer $token';
  }

  void clearAuthToken() {
    dio.options.headers.remove('Authorization');
  }

  Future<Response<dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    return dio.get(path, queryParameters: queryParameters);
  }

  Future<Response<dynamic>> post(String path, {dynamic data}) async {
    return dio.post(path, data: data);
  }

  Future<Response<dynamic>> put(String path, {dynamic data}) async {
    return dio.put(path, data: data);
  }

  Future<Response<dynamic>> patch(String path, {dynamic data}) async {
    return dio.patch(path, data: data);
  }

  Future<Response<dynamic>> delete(String path, {dynamic data}) async {
    return dio.delete(path, data: data);
  }
}