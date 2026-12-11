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

  /// Los pedidos que creó la cuenta con sesión (vista del cliente).
  Future<List<Pedido>> getMine() async {
    final response = await _client.get('/mis-pedidos');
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

  /// Crea el pedido y regresa su folio. Un 503 con folio también es éxito: es el plan B
  /// (el pedido SÍ se creó, con el medio por defecto, porque el modelo no respondió).
  Future<String?> create(
    PedidoCreateRequest request, {
    required String idempotencyKey,
  }) async {
    final response = await _client.post(
      _path,
      data: request.toJson(),
      options: Options(
        headers: {'Idempotency-Key': idempotencyKey},
        validateStatus: (status) =>
            status != null && (status < 300 || status == 503),
      ),
    );
    final data = _unwrapResponse(response.data);
    final folio = data is Map ? data['folio'] : null;
    if (response.statusCode == 503 && folio is! String) {
      // 503 sin folio: de verdad falló (p. ej. la base de datos no respondió).
      throw DioException(
        requestOptions: response.requestOptions,
        response: response,
        type: DioExceptionType.badResponse,
      );
    }
    return folio is String ? folio : null;
  }

  /// Admin: buscarle vehículo ya a un pedido de la cola de espera.
  Future<void> asignarVehiculo(String folio) async {
    await _client.post('$_path/${Uri.encodeComponent(folio)}/asignar');
  }

  Future<void> updateEstado(String folio, String estado) async {
    await _client.patch(
      '$_path/${Uri.encodeComponent(folio)}',
      data: {'estado': estado},
    );
  }

  dynamic _unwrapResponse(dynamic responseData) {
    if (responseData is Map && responseData['data'] != null) {
      return responseData['data'];
    }
    return responseData;
  }
}
