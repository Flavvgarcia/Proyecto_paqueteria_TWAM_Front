import 'package:dio/dio.dart';

import '../../../core/api_client.dart';
import '../../pedidos/models/pedido_detalle.dart';
import '../models/sistema.dart';

/// Endpoints de la pestaña Sistema. Todos piden sesión de admin (menos /comparar).
class SistemaRepository {
  SistemaRepository({Dio? client}) : _client = client ?? ApiClient.dio;

  final Dio _client;

  /// GET /sistema: salud de los 7 servicios y cuánto tardó cada uno.
  Future<EstadoSistema> estado() async {
    final response = await _client.get('/sistema');
    return EstadoSistema.fromJson(_map(response.data));
  }

  /// GET /comparar: el mismo tramo con nuestro Dijkstra y con ORS.
  Future<ComparacionMotores> comparar({
    required double lat,
    required double lng,
    required String medio,
  }) async {
    final response = await _client.get(
      '/comparar',
      queryParameters: {'dlat': lat, 'dlng': lng, 'medio': medio},
    );
    return ComparacionMotores.fromJson(_map(response.data));
  }

  /// `GET /peticiones/<id>`: el pedido que creó la petición con ese X-Request-ID.
  Future<PedidoDetalle> buscarPeticion(String id) async {
    final response = await _client.get('/peticiones/${Uri.encodeComponent(id)}');
    return PedidoDetalle.fromJson(_map(response.data));
  }

  Future<List<CuentaUsuario>> usuarios() async {
    final response = await _client.get('/usuarios');
    final lista = _map(response.data)['usuarios'];
    if (lista is! List) {
      throw const FormatException('El servidor no devolvio la lista de usuarios.');
    }
    return lista
        .whereType<Map>()
        .map((u) => CuentaUsuario.fromJson(Map<String, dynamic>.from(u)))
        .toList();
  }

  Future<CuentaUsuario> crearUsuario({
    required String nombre,
    required String email,
    required String password,
    required String rol,
    String? telefono,
    String? vehiculo,
  }) async {
    final response = await _client.post(
      '/usuarios',
      data: {
        'nombre': nombre,
        'email': email,
        'password': password,
        'rol': rol,
        if (telefono != null && telefono.isNotEmpty) 'telefono': telefono,
        if (vehiculo != null && vehiculo.isNotEmpty) 'vehiculo': vehiculo,
      },
    );
    return _cuenta(response.data);
  }

  /// `PATCH /usuarios/<id>`: cambiar nombre, teléfono, contraseña, vehículo o activo.
  Future<CuentaUsuario> editarUsuario(int id, Map<String, dynamic> cambios) async {
    final response = await _client.patch('/usuarios/$id', data: cambios);
    return _cuenta(response.data);
  }

  CuentaUsuario _cuenta(Object? data) {
    final usuario = _map(data)['usuario'];
    if (usuario is! Map) {
      throw const FormatException('El servidor no devolvio el usuario.');
    }
    return CuentaUsuario.fromJson(Map<String, dynamic>.from(usuario));
  }

  Map<String, dynamic> _map(Object? data) {
    if (data is! Map) {
      throw const FormatException('El servidor devolvio una respuesta no valida.');
    }
    return Map<String, dynamic>.from(data);
  }
}
