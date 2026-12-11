import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiClient {
  ApiClient._();

  static final Dio dio = Dio(
    BaseOptions(
      baseUrl: _requiredBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  );

  static String get _requiredBaseUrl {
    final baseUrl = dotenv.env['URL_BACKEND']?.trim();
    if (baseUrl == null || baseUrl.isEmpty) {
      throw StateError(
        'URL_BACKEND no esta definido en el archivo .env.',
      );
    }
    return baseUrl;
  }

  static void validateConfiguration() {
    _requiredBaseUrl;
  }
}
