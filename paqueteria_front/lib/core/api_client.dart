import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiClient {
  ApiClient._();

  static final Dio dio = Dio(
    BaseOptions(
      baseUrl: _requiredBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      // Crear un pedido consulta clima, rutas, recomendar y flota: con ORS lento puede tardar
      // más de 10 s. Si se corta antes, el pedido SÍ se crea pero la app muestra error
      // (al reintentar no se duplica: se reusa la misma Idempotency-Key).
      receiveTimeout: const Duration(seconds: 30),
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
