/// Una cuenta de la plataforma. El rol decide a qué pantalla entra:
/// - admin: panel de administración (dashboard, envíos, flota)
/// - repartidor: la ruta de SU vehículo
/// - cliente: sus pedidos
class Usuario {
  const Usuario({
    required this.id,
    required this.nombre,
    required this.rol,
    this.email,
    this.telefono,
    this.vehiculo,
  });

  static const roles = ['admin', 'repartidor', 'cliente'];

  final int? id;
  final String nombre;
  final String rol;
  final String? email;
  final String? telefono;
  final String? vehiculo;

  bool get esAdmin => rol == 'admin';
  bool get esRepartidor => rol == 'repartidor';
  bool get esCliente => rol == 'cliente';

  String get inicial {
    final limpio = nombre.trim();
    return limpio.isEmpty ? '?' : limpio[0].toUpperCase();
  }

  String get rolLegible => switch (rol) {
    'admin' => 'Administrador',
    'repartidor' => 'Repartidor${vehiculo == null ? '' : ' · $vehiculo'}',
    _ => 'Cliente',
  };

  /// La pantalla a la que entra al iniciar sesión.
  String get inicio => switch (rol) {
    'admin' => '/dashboard',
    'repartidor' when vehiculo != null =>
      '/repartidor/ruta/${Uri.encodeComponent(vehiculo!)}?motor=dijkstra',
    _ => '/mis-pedidos',
  };

  factory Usuario.fromJson(Map<String, dynamic> json) {
    final rol = json['rol'];
    final nombre = json['nombre'];
    if (rol is! String || !roles.contains(rol)) {
      throw const FormatException('El servidor devolvio un rol de usuario no valido.');
    }
    if (nombre is! String) {
      throw const FormatException('El servidor devolvio un usuario sin nombre.');
    }
    String? texto(Object? valor) => valor is String && valor.isNotEmpty ? valor : null;
    return Usuario(
      id: json['id'] is int ? json['id'] as int : null,
      nombre: nombre,
      rol: rol,
      email: texto(json['email']),
      telefono: texto(json['telefono']),
      vehiculo: texto(json['vehiculo']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'nombre': nombre,
    'rol': rol,
    'email': email,
    'telefono': telefono,
    'vehiculo': vehiculo,
  };
}

/// Lo que regresa el backend al iniciar sesión o registrarse.
class SesionIniciada {
  const SesionIniciada({required this.token, required this.usuario});

  final String token;
  final Usuario usuario;

  factory SesionIniciada.fromJson(Map<String, dynamic> json) {
    final token = json['token'];
    final usuario = json['usuario'];
    if (token is! String || token.isEmpty || usuario is! Map) {
      throw const FormatException('El servidor devolvio una sesion no valida.');
    }
    return SesionIniciada(
      token: token,
      usuario: Usuario.fromJson(Map<String, dynamic>.from(usuario)),
    );
  }
}
