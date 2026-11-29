import 'package:dio/dio.dart';

import '../../../core/api_client.dart';

class OperadorRepository {
  OperadorRepository({Dio? client}) : _client = client ?? ApiClient.dio;

  final Dio _client;

  Future<bool> validarClave(String clave) async {
    final response = await _client.get(
      '/operador',
      options: Options(
        headers: {'Authorization': 'Bearer $clave'},
      ),
    );
    final data = response.data;
    if (data is! Map || data['operador'] is! bool) {
      throw const FormatException(
        'El servidor devolvio una respuesta de operador invalida.',
      );
    }
    return data['operador'] as bool;
  }
}
