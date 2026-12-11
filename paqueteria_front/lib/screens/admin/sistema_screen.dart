import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/tema.dart';
import '../../data/auth/service/auth_service.dart';
import '../../data/pedidos/models/pedido_detalle.dart';
import '../../data/sistema/models/sistema.dart';
import '../../data/sistema/repository/sistema_repository.dart';
import '../../widgets/admin_layout.dart';
import '../../widgets/comunes/traza_panel.dart';

/// Pestaña Sistema (solo admin): enseña la arquitectura funcionando.
///   - Salud de los 7 servicios y cuánto tarda cada uno (GET /sistema).
///   - Comparador de motores: el mismo tramo con Dijkstra y con ORS (GET /comparar).
///   - Buscar un pedido por su X-Request-ID (GET /peticiones/<id>).
///   - Cuentas: dar de alta repartidores, restablecer contraseñas, desactivar.
class SistemaScreen extends StatelessWidget {
  const SistemaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AdminLayout(
      currentRoute: '/sistema',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compacto = constraints.maxWidth < 760;
          return SingleChildScrollView(
            padding: EdgeInsets.all(compacto ? 16 : 28),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Sistema', style: Tema.titulo),
                    SizedBox(height: 4),
                    Text(
                      'Los 7 servicios de la plataforma funcionando: cómo están, '
                      'cómo calculan y quién puede entrar.',
                      style: Tema.cuerpo,
                    ),
                    SizedBox(height: 22),
                    _SaludServicios(),
                    SizedBox(height: 22),
                    _ComparadorMotores(),
                    SizedBox(height: 22),
                    _BuscarPeticion(),
                    SizedBox(height: 22),
                    _Usuarios(),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Seccion extends StatelessWidget {
  const _Seccion({
    required this.titulo,
    required this.descripcion,
    required this.child,
    this.accion,
  });

  final String titulo;
  final String descripcion;
  final Widget child;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: Tema.cajaTarjeta(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      style: const TextStyle(
                        color: Tema.texto,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(descripcion, style: Tema.cuerpo),
                  ],
                ),
              ),
              if (accion != null) accion!,
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

// ── Salud de los servicios ──────────────────────────────────────────────────────

class _SaludServicios extends StatefulWidget {
  const _SaludServicios();

  @override
  State<_SaludServicios> createState() => _SaludServiciosState();
}

class _SaludServiciosState extends State<_SaludServicios> {
  final _repo = SistemaRepository();
  EstadoSistema? _estado;
  String? _error;
  bool _cargando = false;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final estado = await _repo.estado();
      if (mounted) setState(() => _estado = estado);
    } catch (e) {
      if (mounted) setState(() => _error = mensajeDeError(e));
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final estado = _estado;
    return _Seccion(
      titulo: 'Salud de los servicios',
      descripcion: estado == null
          ? 'Cada servicio contesta su GET /salud.'
          : 'Consultado a las ${soloHora(estado.hora)} · '
                '${estado.caidos == 0 ? 'todos responden' : '${estado.caidos} con problemas'}',
      accion: IconButton(
        tooltip: 'Volver a consultar',
        onPressed: _cargando ? null : _cargar,
        icon: _cargando
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.refresh),
      ),
      child: _error != null
          ? Text(_error!, style: const TextStyle(color: Tema.mal))
          : estado == null
          ? const Center(child: CircularProgressIndicator())
          : LayoutBuilder(
              builder: (context, constraints) {
                final columnas = constraints.maxWidth >= 900
                    ? 4
                    : constraints.maxWidth >= 560
                    ? 2
                    : 1;
                final ancho = (constraints.maxWidth - 12 * (columnas - 1)) / columnas;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final s in estado.servicios)
                      SizedBox(width: ancho, child: _TarjetaServicio(salud: s)),
                  ],
                );
              },
            ),
    );
  }
}

class _TarjetaServicio extends StatelessWidget {
  const _TarjetaServicio({required this.salud});

  final SaludServicio salud;

  static const _queHace = {
    'gateway': 'nginx: la única puerta de entrada',
    'pedidos': 'orquesta todo y guarda los pedidos',
    'recomendar': 'modelo de IA + reglas del negocio',
    'rutas': 'ORS y nuestro Dijkstra',
    'clima': 'pronóstico de Open-Meteo',
    'flota': 'vehículos, paradas y 2-opt',
    'asistente': 'chat con clasificador de intenciones',
  };

  @override
  Widget build(BuildContext context) {
    final color = salud.ok
        ? Tema.bien
        : salud.estado == 'no responde'
        ? Tema.mal
        : Tema.aviso;
    final extra = _extra();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Tema.suave,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(radius: 5, backgroundColor: Tema.deServicio(salud.servicio)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  salud.servicio,
                  style: const TextStyle(color: Tema.texto, fontWeight: FontWeight.w800),
                ),
              ),
              Icon(
                salud.ok ? Icons.check_circle : Icons.error_outline,
                size: 16,
                color: color,
              ),
              const SizedBox(width: 4),
              Text(
                salud.estado,
                style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(_queHace[salud.servicio] ?? '', style: Tema.etiqueta),
          const SizedBox(height: 8),
          Text(
            [
              if (salud.ms != null) '${formatoNumero(salud.ms!)} ms',
              if (salud.http != null) 'HTTP ${salud.http}',
              if (extra != null) extra,
            ].join(' · '),
            style: Tema.mono,
          ),
        ],
      ),
    );
  }

  /// Un dato interesante del /salud de cada servicio, si lo trae.
  String? _extra() {
    final d = salud.detalle;
    final intenciones = d['intenciones'];
    if (intenciones is List) return '${intenciones.length} intenciones';
    if (d['base_de_datos'] is String) return 'base: ${d['base_de_datos']}';
    if (d['vehiculos'] is num) return '${d['vehiculos']} vehículos';
    if (d['error'] is String) return d['error'] as String;
    if (d['nota'] is String) return d['nota'] as String;
    return null;
  }
}

// ── Comparador de motores ───────────────────────────────────────────────────────

class _ComparadorMotores extends StatefulWidget {
  const _ComparadorMotores();

  @override
  State<_ComparadorMotores> createState() => _ComparadorMotoresState();
}

class _ComparadorMotoresState extends State<_ComparadorMotores> {
  final _repo = SistemaRepository();
  // Por defecto, el centro histórico de Morelia (a unos 3 km del almacén en el TecNM).
  final _lat = TextEditingController(text: '19.7024');
  final _lng = TextEditingController(text: '-101.1923');
  String _medio = 'moto';
  ComparacionMotores? _resultado;
  String? _error;
  bool _cargando = false;

  @override
  void dispose() {
    _lat.dispose();
    _lng.dispose();
    super.dispose();
  }

  Future<void> _comparar() async {
    final lat = double.tryParse(_lat.text.trim());
    final lng = double.tryParse(_lng.text.trim());
    if (lat == null || lng == null) {
      setState(() => _error = 'Escribe la latitud y la longitud como números.');
      return;
    }
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final r = await _repo.comparar(lat: lat, lng: lng, medio: _medio);
      if (mounted) setState(() => _resultado = r);
    } catch (e) {
      if (mounted) setState(() => _error = mensajeDeError(e));
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = _resultado;
    return _Seccion(
      titulo: 'Comparar motores de ruta',
      descripcion:
          'El mismo tramo desde el almacén con nuestro Dijkstra (sobre el mapa de calles '
          'de Morelia) y con OpenRouteService.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(width: 150, child: _campo(_lat, 'Latitud destino')),
              SizedBox(width: 150, child: _campo(_lng, 'Longitud destino')),
              DropdownButton<String>(
                value: _medio,
                items: const [
                  DropdownMenuItem(value: 'bicicleta', child: Text('Bicicleta')),
                  DropdownMenuItem(value: 'moto', child: Text('Moto')),
                  DropdownMenuItem(value: 'camioneta', child: Text('Camioneta')),
                ],
                onChanged: (v) => setState(() => _medio = v ?? 'moto'),
              ),
              FilledButton.icon(
                onPressed: _cargando ? null : _comparar,
                icon: const Icon(Icons.compare_arrows),
                label: Text(_cargando ? 'Calculando…' : 'Comparar'),
              ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: const TextStyle(color: Tema.mal)),
          ],
          if (r != null) ...[
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _ResultadoMotorCaja(
                  nombre: 'Dijkstra (propio)',
                  r: r.dijkstra,
                  color: Tema.deServicio('recomendar'),
                ),
                _ResultadoMotorCaja(
                  nombre: 'OpenRouteService',
                  r: r.ors,
                  color: Tema.azul,
                ),
              ],
            ),
            if (r.diferenciaPorciento != null) ...[
              const SizedBox(height: 10),
              Text(
                'Dijkstra salió ${r.diferenciaPorciento! >= 0 ? '+' : ''}'
                '${formatoNumero(r.diferenciaPorciento!)} % '
                '${r.diferenciaPorciento! >= 0 ? 'más largo' : 'más corto'} que ORS.',
                style: Tema.cuerpo,
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _campo(TextEditingController c, String etiqueta) => TextField(
    controller: c,
    keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
    decoration: InputDecoration(labelText: etiqueta, isDense: true, border: const OutlineInputBorder()),
  );
}

class _ResultadoMotorCaja extends StatelessWidget {
  const _ResultadoMotorCaja({required this.nombre, required this.r, required this.color});

  final String nombre;
  final ResultadoMotor r;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 260,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Tema.suave,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(radius: 5, backgroundColor: color),
              const SizedBox(width: 8),
              Text(nombre, style: const TextStyle(color: Tema.texto, fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 8),
          if (r.error != null)
            Text(r.error!, style: const TextStyle(color: Tema.aviso))
          else ...[
            Text(
              '${r.km == null ? '—' : formatoNumero(r.km!, decimales: 2)} km · '
              '${r.minutos == null ? '—' : formatoNumero(r.minutos!)} min',
              style: Tema.cifra,
            ),
            const SizedBox(height: 4),
            Text(
              [
                if (r.ms != null) 'respondió en ${formatoNumero(r.ms!)} ms',
                if (r.nodos != null) '${r.nodos} nodos explorados',
              ].join(' · '),
              style: Tema.etiqueta,
            ),
          ],
        ],
      ),
    );
  }
}

// ── Buscar por X-Request-ID ────────────────────────────────────────────────────

class _BuscarPeticion extends StatefulWidget {
  const _BuscarPeticion();

  @override
  State<_BuscarPeticion> createState() => _BuscarPeticionState();
}

class _BuscarPeticionState extends State<_BuscarPeticion> {
  final _repo = SistemaRepository();
  final _id = TextEditingController();
  PedidoDetalle? _pedido;
  String? _error;
  bool _cargando = false;

  @override
  void dispose() {
    _id.dispose();
    super.dispose();
  }

  Future<void> _buscar() async {
    final id = _id.text.trim();
    if (id.isEmpty) return;
    setState(() {
      _cargando = true;
      _error = null;
      _pedido = null;
    });
    try {
      final pedido = await _repo.buscarPeticion(id);
      if (mounted) setState(() => _pedido = pedido);
    } catch (e) {
      final noExiste = e is DioException && e.response?.statusCode == 404;
      if (mounted) {
        setState(
          () => _error = noExiste ? 'Ningún pedido se creó con ese X-Request-ID.' : mensajeDeError(e),
        );
      }
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pedido = _pedido;
    return _Seccion(
      titulo: 'Buscar por X-Request-ID',
      descripcion:
          'El gateway le pone un ID a cada petición y todos los servicios lo escriben en sus '
          'logs. Pega uno para ver qué pedido creó y por dónde pasó.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _id,
                  onSubmitted: (_) => _buscar(),
                  style: Tema.mono,
                  decoration: const InputDecoration(
                    hintText: 'p. ej. 7fa4b6815dd04f4b879493d41ef4c07a',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: _cargando ? null : _buscar,
                icon: const Icon(Icons.search),
                label: const Text('Buscar'),
              ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: const TextStyle(color: Tema.aviso)),
          ],
          if (pedido != null) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('Pedido ${pedido.folio}', style: Tema.tituloTarjeta),
                Text('${nombreMedio(pedido.medio)} · ${pedido.estado}', style: Tema.cuerpo),
                TextButton(
                  onPressed: () => context.go('/envios/${pedido.folio}'),
                  child: const Text('Abrir detalle'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TrazaPanel(pasos: pedido.traza, peticion: pedido.peticion, inicialmenteAbierto: true),
          ],
        ],
      ),
    );
  }
}

// ── Usuarios ───────────────────────────────────────────────────────────────────

class _Usuarios extends StatefulWidget {
  const _Usuarios();

  @override
  State<_Usuarios> createState() => _UsuariosState();
}

class _UsuariosState extends State<_Usuarios> {
  final _repo = SistemaRepository();
  List<CuentaUsuario> _usuarios = const [];
  String? _error;
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final lista = await _repo.usuarios();
      if (mounted) setState(() => _usuarios = lista);
    } catch (e) {
      if (mounted) setState(() => _error = mensajeDeError(e));
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  void _avisar(String texto) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  Future<void> _editar(CuentaUsuario u, Map<String, dynamic> cambios, String ok) async {
    try {
      await _repo.editarUsuario(u.id, cambios);
      _avisar(ok);
      await _cargar();
    } catch (e) {
      _avisar(mensajeDeError(e));
    }
  }

  Future<void> _nuevo() async {
    final creado = await showDialog<bool>(
      context: context,
      builder: (_) => _DialogoNuevoUsuario(repo: _repo),
    );
    if (creado == true) {
      _avisar('Usuario creado');
      await _cargar();
    }
  }

  Future<void> _restablecer(CuentaUsuario u) async {
    final password = await _pedirTexto(
      titulo: 'Nueva contraseña para ${u.nombre}',
      etiqueta: 'Contraseña (8 caracteres o más)',
      oculto: true,
    );
    if (password == null) return;
    if (password.length < 8) {
      _avisar('La contraseña debe tener al menos 8 caracteres');
      return;
    }
    await _editar(u, {'password': password}, 'Contraseña cambiada: sus sesiones se cerraron');
  }

  Future<void> _cambiarVehiculo(CuentaUsuario u) async {
    final vehiculo = await _pedirTexto(
      titulo: 'Vehículo de ${u.nombre}',
      etiqueta: 'Clave del vehículo, p. ej. MOTO-01',
      inicial: u.vehiculo,
    );
    if (vehiculo == null || vehiculo.trim().isEmpty) return;
    await _editar(u, {'vehiculo': vehiculo.trim().toUpperCase()}, 'Vehículo asignado');
  }

  Future<String?> _pedirTexto({
    required String titulo,
    required String etiqueta,
    String? inicial,
    bool oculto = false,
  }) {
    final c = TextEditingController(text: inicial);
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(titulo),
        content: TextField(
          controller: c,
          obscureText: oculto,
          autofocus: true,
          decoration: InputDecoration(labelText: etiqueta),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, c.text), child: const Text('Guardar')),
        ],
      ),
    ).whenComplete(c.dispose);
  }

  @override
  Widget build(BuildContext context) {
    return _Seccion(
      titulo: 'Usuarios',
      descripcion:
          'Los clientes se registran solos. Aquí se dan de alta repartidores y otros admins. '
          'Desactivar o cambiar la contraseña cierra todas sus sesiones.',
      accion: FilledButton.icon(
        onPressed: _nuevo,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Nuevo'),
      ),
      child: _cargando && _usuarios.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Text(_error!, style: const TextStyle(color: Tema.mal))
          : Column(
              children: [
                for (final u in _usuarios)
                  _FilaUsuario(
                    usuario: u,
                    onActivo: (valor) => _editar(
                      u,
                      {'activo': valor},
                      valor ? 'Cuenta activada' : 'Cuenta desactivada: sus sesiones se cerraron',
                    ),
                    onRestablecer: () => _restablecer(u),
                    onVehiculo: u.rol == 'repartidor' ? () => _cambiarVehiculo(u) : null,
                  ),
              ],
            ),
    );
  }
}

class _FilaUsuario extends StatelessWidget {
  const _FilaUsuario({
    required this.usuario,
    required this.onActivo,
    required this.onRestablecer,
    required this.onVehiculo,
  });

  final CuentaUsuario usuario;
  final ValueChanged<bool> onActivo;
  final VoidCallback onRestablecer;
  final VoidCallback? onVehiculo;

  @override
  Widget build(BuildContext context) {
    final (color, fondo) = switch (usuario.rol) {
      'admin' => (Tema.azul, Tema.infoFondo),
      'repartidor' => (Tema.aviso, Tema.avisoFondo),
      _ => (Tema.bien, Tema.bienFondo),
    };
    return Opacity(
      opacity: usuario.activo ? 1 : 0.55,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Tema.borde)),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 17,
              backgroundColor: fondo,
              child: Text(
                usuario.nombre.isEmpty ? '?' : usuario.nombre[0].toUpperCase(),
                style: TextStyle(color: color, fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(usuario.nombre, style: const TextStyle(color: Tema.texto, fontWeight: FontWeight.w700)),
                  Text(
                    [
                      if (usuario.email != null) usuario.email!,
                      if (usuario.vehiculo != null) 'vehículo ${usuario.vehiculo}',
                    ].join(' · '),
                    style: Tema.etiqueta,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(20)),
              child: Text(usuario.rol, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 8),
            Tooltip(
              message: usuario.activo ? 'Activa' : 'Desactivada',
              child: Switch(value: usuario.activo, onChanged: onActivo),
            ),
            PopupMenuButton<String>(
              tooltip: 'Más acciones',
              onSelected: (accion) {
                if (accion == 'password') onRestablecer();
                if (accion == 'vehiculo') onVehiculo?.call();
              },
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'password', child: Text('Restablecer contraseña')),
                if (onVehiculo != null)
                  const PopupMenuItem(value: 'vehiculo', child: Text('Cambiar vehículo')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DialogoNuevoUsuario extends StatefulWidget {
  const _DialogoNuevoUsuario({required this.repo});

  final SistemaRepository repo;

  @override
  State<_DialogoNuevoUsuario> createState() => _DialogoNuevoUsuarioState();
}

class _DialogoNuevoUsuarioState extends State<_DialogoNuevoUsuario> {
  final _nombre = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _vehiculo = TextEditingController();
  String _rol = 'repartidor';
  String? _error;
  bool _guardando = false;

  @override
  void dispose() {
    for (final c in [_nombre, _email, _password, _vehiculo]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _guardar() async {
    setState(() {
      _guardando = true;
      _error = null;
    });
    try {
      await widget.repo.crearUsuario(
        nombre: _nombre.text.trim(),
        email: _email.text.trim(),
        password: _password.text,
        rol: _rol,
        vehiculo: _rol == 'repartidor' ? _vehiculo.text.trim().toUpperCase() : null,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => _error = mensajeDeError(e));
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nuevo usuario'),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: _rol,
              decoration: const InputDecoration(labelText: 'Rol'),
              items: const [
                DropdownMenuItem(value: 'repartidor', child: Text('Repartidor')),
                DropdownMenuItem(value: 'admin', child: Text('Administrador')),
                DropdownMenuItem(value: 'cliente', child: Text('Cliente')),
              ],
              onChanged: (v) => setState(() => _rol = v ?? 'repartidor'),
            ),
            TextField(controller: _nombre, decoration: const InputDecoration(labelText: 'Nombre')),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Correo'),
            ),
            TextField(
              controller: _password,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Contraseña (8 o más)'),
            ),
            if (_rol == 'repartidor')
              TextField(
                controller: _vehiculo,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(labelText: 'Vehículo, p. ej. BICI-02'),
              ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: Tema.mal)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _guardando ? null : () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _guardando ? null : _guardar,
          child: Text(_guardando ? 'Guardando…' : 'Crear'),
        ),
      ],
    );
  }
}
