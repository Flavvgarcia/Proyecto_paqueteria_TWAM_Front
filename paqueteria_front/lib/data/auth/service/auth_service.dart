import 'package:dio/dio.dart';

import '../../../core/sesion.dart';
import '../models/usuario.dart';
import '../repository/auth_repository.dart';

class AuthService {
  AuthService({AuthRepository? repository})
    : _repository = repository ?? AuthRepository();

  final AuthRepository _repository;

  Future<Usuario> iniciarSesion(String email, String password) async {
    final sesion = await _repository.login(email: email, password: password);
    Sesion.iniciar(sesion.token, sesion.usuario);
    return sesion.usuario;
  }

  /// Crea una cuenta de CLIENTE (el backend no deja registrarse con otro rol) y entra de una vez.
  Future<Usuario> registrarse({
    required String nombre,
    required String email,
    required String password,
    String? telefono,
  }) async {
    final sesion = await _repository.registro(
      nombre: nombre,
      email: email,
      password: password,
      telefono: telefono,
    );
    Sesion.iniciar(sesion.token, sesion.usuario);
    return sesion.usuario;
  }

  /// Al abrir la app: recupera la sesión guardada y le pregunta al backend si sigue viva.
  /// Si el backend dice que no (401), se cierra. Si el backend no responde, se conserva
  /// (cada pantalla mostrará su error de conexión).
  Future<void> restaurarSesion() async {
    if (!Sesion.cargarGuardada()) return;
    try {
      final usuario = await _repository.yo();
      Sesion.iniciar(Sesion.token!, usuario);
    } on DioException catch (error) {
      if (error.response?.statusCode == 401) Sesion.cerrar();
    } catch (_) {
      Sesion.cerrar();
    }
  }

  Future<void> cerrarSesion() async {
    try {
      await _repository.logout();
    } catch (_) {
      // Aunque el backend no responda, la sesión se cierra en la app.
    }
    Sesion.cerrar();
  }
}

/// Mensaje legible para un error de login/registro/peticiones con sesión.
String mensajeDeError(Object error) {
  if (error is DioException) {
    final data = error.response?.data;
    if (data is Map) {
      final errores = data['errores'];
      if (errores is Map && errores.isNotEmpty) {
        return errores.values.whereType<String>().join('\n');
      }
      final mensaje = data['error'] ?? data['message'];
      if (mensaje is String && mensaje.isNotEmpty) return mensaje;
    }
    if (error.response?.statusCode == 429) {
      return 'Demasiados intentos. Espera un minuto.';
    }
    if (error.response?.statusCode != null) {
      return 'Error HTTP ${error.response!.statusCode}.';
    }
    if (error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout) {
      return 'No se pudo conectar con el servidor. ¿Está corriendo el backend?';
    }
    if (error.type == DioExceptionType.receiveTimeout) {
      return 'El servidor tardó demasiado en responder.';
    }
  }
  return error.toString();
}
