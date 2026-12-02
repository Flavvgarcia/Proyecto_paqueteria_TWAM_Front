import 'package:dio/dio.dart';

import '../../../core/api_client.dart';
import '../models/repartidor_ruta.dart';

class RepartidorRepository {
  RepartidorRepository({Dio? client}) : _client = client ?? ApiClient.dio;

  final Dio _client;

  Future<RepartidorRuta> obtenerRuta(
    String vehiculoId, {
    required String motor,
  }) async {
    final response = await _client.get(
      '/repartidor/${Uri.encodeComponent(vehiculoId)}',
      queryParameters: {'motor': motor},
    );
    final data = response.data;
    if (data is! Map) {
      throw const FormatException('El servidor devolvio una ruta no valida.');
    }
    return RepartidorRuta.fromJson(Map<String, dynamic>.from(data));
  }
}
