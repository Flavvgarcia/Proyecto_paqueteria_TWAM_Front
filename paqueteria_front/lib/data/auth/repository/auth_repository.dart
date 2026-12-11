import 'package:dio/dio.dart';

import '../../../core/api_client.dart';
import '../models/usuario.dart';

/// Habla con los endpoints de usuarios del backend (pedidos/auth.py, a través del gateway).
class AuthRepository {
  AuthRepository({Dio? client}) : _client = client ?? ApiClient.dio;

  final Dio _client;

  Future<SesionIniciada> login({
    required String email,
    required String password,
  }) async {
    final response = await _client.post(
      '/auth/login',
      data: {'email': email, 'password': password},
    );
    return SesionIniciada.fromJson(_map(response.data));
  }

  Future<SesionIniciada> registro({
    required String nombre,
    required String email,
    required String password,
    String? telefono,
  }) async {
    final response = await _client.post(
      '/auth/registro',
      data: {
        'nombre': nombre,
        'email': email,
        'password': password,
        if (telefono != null && telefono.isNotEmpty) 'telefono': telefono,
      },
    );
    return SesionIniciada.fromJson(_map(response.data));
  }

  /// Quién es el dueño del token actual (sirve para saber si la sesión sigue viva).
  Future<Usuario> yo() async {
    final response = await _client.get('/auth/yo');
    final usuario = _map(response.data)['usuario'];
    if (usuario is! Map) {
      throw const FormatException('El servidor no devolvio el usuario.');
    }
    return Usuario.fromJson(Map<String, dynamic>.from(usuario));
  }

  Future<void> logout() async {
    await _client.post('/auth/logout');
  }

  Map<String, dynamic> _map(Object? data) {
    if (data is! Map) {
      throw const FormatException('El servidor devolvio una respuesta no valida.');
    }
    return Map<String, dynamic>.from(data);
  }
}
