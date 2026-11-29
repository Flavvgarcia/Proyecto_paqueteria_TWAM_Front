import 'api_client.dart';

class OperadorSession {
  OperadorSession._();

  static bool get isAuthenticated =>
      ApiClient.dio.options.headers.containsKey('Authorization');

  static void start(String clave) {
    ApiClient.dio.options.headers['Authorization'] = 'Bearer $clave';
  }

  static void end() {
    ApiClient.dio.options.headers.remove('Authorization');
  }
}
