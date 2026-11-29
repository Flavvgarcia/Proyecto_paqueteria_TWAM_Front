import 'package:dio/dio.dart';

import '../../../core/api_client.dart';
import '../models/pedido.dart';
import '../models/pedido_create_request.dart';
import '../models/pedido_detalle.dart';

class PedidoRepository {
  PedidoRepository({Dio? client}) : _client = client ?? ApiClient.dio;

  final Dio _client;
  static const String _path = '/pedidos';

  Future<List<Pedido>> getAll() async {
    final response = await _client.get(_path);
    final data = _unwrapResponse(response.data);
    if (data is! List) {
      throw const FormatException(
        'El servidor no devolvio una lista de pedidos.',
      );
    }
    return data
        .whereType<Map>()
        .map((json) => Pedido.fromJson(Map<String, dynamic>.from(json)))
        .toList();
  }

  Future<Pedido> getById(String key) async {
    final response = await _client.get('$_path/$key');
    final data = _unwrapResponse(response.data);
    if (data is! Map) {
      throw const FormatException('El servidor no devolvio un pedido valido.');
    }
    return Pedido.fromJson(Map<String, dynamic>.from(data));
  }

  Future<PedidoDetalle> getDetalle(String folio) async {
    final response = await _client.get('$_path/${Uri.encodeComponent(folio)}');
    final data = _unwrapResponse(response.data);
    if (data is! Map) {
      throw const FormatException(
        'El servidor no devolvio un detalle de pedido valido.',
      );
    }
    return PedidoDetalle.fromJson(Map<String, dynamic>.from(data));
  }

  Future<void> create(
    PedidoCreateRequest request, {
    required String idempotencyKey,
  }) async {
    await _client.post(
      _path,
      data: request.toJson(),
      options: Options(headers: {'Idempotency-Key': idempotencyKey}),
    );
  }

  Future<Pedido> update(String key, Pedido pedido) async {
    final response = await _client.put('$_path/$key', data: pedido.toJson());
    final data = _unwrapResponse(response.data);
    if (data is! Map) {
      throw const FormatException(
        'El servidor no devolvio el pedido actualizado.',
      );
    }
    return Pedido.fromJson(Map<String, dynamic>.from(data));
  }

  Future<void> updateEstado(String folio, String estado) async {
    await _client.patch(
      '$_path/${Uri.encodeComponent(folio)}',
      data: {'estado': estado},
    );
  }

  Future<void> delete(String key) async {
    await _client.delete('$_path/$key');
  } // Method Invalid: Eliminar un pedido por su clave

  dynamic _unwrapResponse(dynamic responseData) {
    if (responseData is Map && responseData['data'] != null) {
      return responseData['data'];
    }
    return responseData;
  }
}
