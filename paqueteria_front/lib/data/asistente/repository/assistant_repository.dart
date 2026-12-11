import 'package:dio/dio.dart';

import '../../../core/api_client.dart';

class AssistantRepository {
  AssistantRepository({Dio? client}) : _client = client ?? ApiClient.dio;

  final Dio _client;

  Future<Map<String, dynamic>> sendMessage(
    String message, {
    String? folio,
  }) async {
    final data = <String, dynamic>{'mensaje': message};
    if (folio != null) data['folio'] = folio;

    final response = await _client.post('/asistente', data: data);
    if (response.data is! Map) {
      throw const FormatException(
        'El servidor devolvio una respuesta del asistente no valida.',
      );
    }
    return Map<String, dynamic>.from(response.data as Map);
  }
}
