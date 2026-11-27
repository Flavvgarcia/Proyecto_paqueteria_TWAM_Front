import 'package:dio/dio.dart';

import '../../../core/api_client.dart';
import '../models/flota.dart';

class FlotaRepository {
  FlotaRepository({Dio? client}) : _client = client ?? ApiClient.dio;

  final Dio _client;
  static const String _path = '/flota';

  Future<Flota> getFlota() async {
    final response = await _client.get(_path);
    final responseData = response.data;
    final data =
        responseData is Map && responseData['data'] is Map<String, dynamic>
        ? responseData['data']
        : responseData;

    if (data is! Map) {
      throw const FormatException(
        'El servidor no devolvio un objeto de flota valido.',
      );
    }
    return Flota.fromJson(Map<String, dynamic>.from(data));
  }
}
