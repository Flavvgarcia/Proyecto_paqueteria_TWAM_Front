import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/tema.dart';
import '../../data/auth/service/auth_service.dart';
import '../../data/flota/models/flota.dart';
import '../../data/flota/service/flota_service.dart';
import '../../data/pedidos/models/pedido_detalle.dart';
import '../../data/sistema/models/sistema.dart';
import '../../data/sistema/repository/sistema_repository.dart';
import '../../widgets/admin_layout.dart';
import '../../widgets/comunes/traza_panel.dart';

/// Pestaña Sistema (solo admin): enseña la arquitectura funcionando.
///   - Salud de los 7 servicios y cuánto tarda cada uno (GET /sistema).
///   - Comparador de motores: el mismo tramo con Dijkstra y con ORS (GET /comparar).
///   - Buscar un pedido por su X-Request-ID (`GET /peticiones/<id>`).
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
              ?accion,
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
              ?extra,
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
      builder: (_) => _DialogoNuevoUsuario(repo: _repo, ocupados: _vehiculosOcupados()),
    );
    if (creado == true) {
      _avisar('Usuario creado');
      await _cargar();
    }
  }

  /// Vehículos que ya tienen un repartidor activo (el backend no deja repetirlos).
  Set<String> _vehiculosOcupados({int? salvoUsuario}) => {
    for (final u in _usuarios)
      if (u.rol == 'repartidor' && u.activo && u.vehiculo != null && u.id != salvoUsuario)
        u.vehiculo!,
  };

  Future<void> _restablecer(CuentaUsuario u) async {
    final password = await showDialog<String>(
      context: context,
      builder: (_) => _DialogoContrasena(nombre: u.nombre),
    );
    if (password == null) return;
    await _editar(u, {'password': password}, 'Contraseña cambiada: sus sesiones se cerraron');
  }

  Future<void> _cambiarVehiculo(CuentaUsuario u) async {
    final vehiculo = await showDialog<String>(
      context: context,
      builder: (_) => _DialogoVehiculo(
        nombre: u.nombre,
        actual: u.vehiculo,
        ocupados: _vehiculosOcupados(salvoUsuario: u.id),
      ),
    );
    if (vehiculo == null || vehiculo == u.vehiculo) return;
    await _editar(u, {'vehiculo': vehiculo}, 'Vehículo asignado: $vehiculo');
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

/// Alta de una cuenta: primero el rol (con lo que puede hacer cada uno), luego los datos y,
/// si es repartidor, el vehículo elegido de la flota real.
class _DialogoNuevoUsuario extends StatefulWidget {
  const _DialogoNuevoUsuario({required this.repo, required this.ocupados});

  final SistemaRepository repo;
  final Set<String> ocupados;

  @override
  State<_DialogoNuevoUsuario> createState() => _DialogoNuevoUsuarioState();
}

class _DialogoNuevoUsuarioState extends State<_DialogoNuevoUsuario> {
  final _form = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _email = TextEditingController();
  final _telefono = TextEditingController();
  final _password = TextEditingController();
  String _rol = 'repartidor';
  String? _vehiculo;
  bool _verPassword = false;
  String? _error;
  bool _guardando = false;

  static const _roles = {
    'repartidor': (Icons.delivery_dining, 'Repartidor', 'Ve solo la ruta de su vehículo y marca las entregas.'),
    'admin': (Icons.admin_panel_settings_outlined, 'Administrador', 'Ve y cambia todo: envíos, flota, usuarios.'),
    'cliente': (Icons.person_outline, 'Cliente', 'Crea envíos y sigue los suyos. Normalmente se registran solos.'),
  };

  @override
  void dispose() {
    for (final c in [_nombre, _email, _telefono, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!(_form.currentState?.validate() ?? false)) return;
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
        telefono: _telefono.text.trim(),
        vehiculo: _rol == 'repartidor' ? _vehiculo : null,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => _error = mensajeDeError(e));
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  InputDecoration _decoracion(String etiqueta, IconData icono, {Widget? sufijo, String? ayuda}) =>
      InputDecoration(
        labelText: etiqueta,
        helperText: ayuda,
        prefixIcon: Icon(icono, size: 20),
        suffixIcon: sufijo,
        filled: true,
        fillColor: Tema.suave,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final rolInfo = _roles[_rol]!;
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Nuevo usuario', style: TextStyle(color: Tema.texto, fontSize: 22, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                const Text('Elige qué tipo de cuenta es y llena sus datos.', style: Tema.cuerpo),
                const SizedBox(height: 20),
                const Text('Tipo de cuenta', style: Tema.etiqueta),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: [
                    for (final entrada in _roles.entries)
                      ButtonSegment(
                        value: entrada.key,
                        icon: Icon(entrada.value.$1, size: 18),
                        label: Text(entrada.value.$2),
                      ),
                  ],
                  selected: {_rol},
                  showSelectedIcon: false,
                  onSelectionChanged: (seleccion) => setState(() => _rol = seleccion.first),
                ),
                const SizedBox(height: 8),
                Text(rolInfo.$3, style: Tema.etiqueta),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _nombre,
                  textCapitalization: TextCapitalization.words,
                  decoration: _decoracion('Nombre completo', Icons.badge_outlined),
                  validator: (v) => (v ?? '').trim().length < 2 ? 'Escribe su nombre' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: _decoracion('Correo', Icons.alternate_email),
                  validator: (v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch((v ?? '').trim())
                      ? null
                      : 'Escribe un correo válido',
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _telefono,
                  keyboardType: TextInputType.phone,
                  decoration: _decoracion('Teléfono (opcional)', Icons.phone_outlined),
                  validator: (v) {
                    final t = (v ?? '').trim();
                    return t.isEmpty || RegExp(r'^\d{10}$').hasMatch(t) ? null : 'Deben ser 10 dígitos';
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _password,
                  obscureText: !_verPassword,
                  decoration: _decoracion(
                    'Contraseña',
                    Icons.lock_outline,
                    ayuda: 'Al menos 8 caracteres. Compártela con la persona por un medio seguro.',
                    sufijo: IconButton(
                      tooltip: _verPassword ? 'Ocultar' : 'Mostrar',
                      icon: Icon(_verPassword ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => setState(() => _verPassword = !_verPassword),
                    ),
                  ),
                  validator: (v) => (v ?? '').length < 8 ? 'Mínimo 8 caracteres' : null,
                ),
                if (_rol == 'repartidor') ...[
                  const SizedBox(height: 12),
                  _SelectorVehiculo(
                    valor: _vehiculo,
                    ocupados: widget.ocupados,
                    onChanged: (v) => setState(() => _vehiculo = v),
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Tema.malFondo, borderRadius: BorderRadius.circular(10)),
                    child: Text(_error!, style: const TextStyle(color: Tema.mal)),
                  ),
                ],
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: _guardando ? null : () => Navigator.pop(context, false),
                      child: const Text('Cancelar'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: _guardando ? null : _guardar,
                      icon: _guardando
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.person_add_alt_1, size: 18),
                      label: Text('Crear ${rolInfo.$2.toLowerCase()}'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Lista desplegable con los vehículos REALES de la flota (GET /flota). Los que ya tienen
/// un repartidor activo salen deshabilitados, porque el backend no deja repetirlos.
class _SelectorVehiculo extends StatefulWidget {
  const _SelectorVehiculo({required this.valor, required this.ocupados, required this.onChanged});

  final String? valor;
  final Set<String> ocupados;
  final ValueChanged<String?> onChanged;

  @override
  State<_SelectorVehiculo> createState() => _SelectorVehiculoState();
}

class _SelectorVehiculoState extends State<_SelectorVehiculo> {
  late final Future<List<Vehiculo>> _vehiculos = FlotaService()
      .obtenerFlota()
      .then((f) => [...f.vehiculos]..sort((a, b) => a.clave.compareTo(b.clave)));

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Vehiculo>>(
      future: _vehiculos,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Text('No se pudo cargar la flota: ${mensajeDeError(snapshot.error!)}',
              style: const TextStyle(color: Tema.mal));
        }
        if (!snapshot.hasData) return const LinearProgressIndicator();
        final vehiculos = snapshot.data!;
        return DropdownButtonFormField<String>(
          initialValue: widget.valor,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: 'Vehículo',
            prefixIcon: const Icon(Icons.local_shipping_outlined, size: 20),
            filled: true,
            fillColor: Tema.suave,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
          ),
          validator: (v) => v == null ? 'Elige su vehículo' : null,
          items: [
            for (final v in vehiculos)
              DropdownMenuItem(
                value: v.clave,
                enabled: !widget.ocupados.contains(v.clave),
                child: Row(
                  children: [
                    Icon(iconoMedio(v.tipo), size: 18,
                        color: widget.ocupados.contains(v.clave) ? Tema.textoSuave : Tema.azul),
                    const SizedBox(width: 10),
                    Text(v.clave, style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        widget.ocupados.contains(v.clave)
                            ? '${nombreMedio(v.tipo)} · ya tiene repartidor'
                            : '${nombreMedio(v.tipo)} · ${v.estado.replaceAll('_', ' ')}',
                        style: Tema.etiqueta,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
          ],
          onChanged: widget.onChanged,
        );
      },
    );
  }
}

/// Nueva contraseña, con confirmación. Es un StatefulWidget a propósito: el diálogo es dueño
/// de sus controladores y los libera él mismo al cerrarse (antes se liberaban mientras la
/// animación de cierre todavía los usaba, y la pantalla tronaba en rojo).
class _DialogoContrasena extends StatefulWidget {
  const _DialogoContrasena({required this.nombre});

  final String nombre;

  @override
  State<_DialogoContrasena> createState() => _DialogoContrasenaState();
}

class _DialogoContrasenaState extends State<_DialogoContrasena> {
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirmar = TextEditingController();
  bool _ver = false;

  @override
  void dispose() {
    _password.dispose();
    _confirmar.dispose();
    super.dispose();
  }

  void _guardar() {
    if (_form.currentState?.validate() ?? false) Navigator.pop(context, _password.text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Nueva contraseña para ${widget.nombre}'),
      content: SizedBox(
        width: 380,
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Al guardarla se cierran todas sus sesiones abiertas.',
                style: Tema.cuerpo,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _password,
                obscureText: !_ver,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'Contraseña nueva',
                  helperText: 'Al menos 8 caracteres',
                  suffixIcon: IconButton(
                    icon: Icon(_ver ? Icons.visibility_off : Icons.visibility),
                    onPressed: () => setState(() => _ver = !_ver),
                  ),
                ),
                validator: (v) => (v ?? '').length < 8 ? 'Mínimo 8 caracteres' : null,
              ),
              TextFormField(
                controller: _confirmar,
                obscureText: !_ver,
                decoration: const InputDecoration(labelText: 'Repítela'),
                onFieldSubmitted: (_) => _guardar(),
                validator: (v) => v != _password.text ? 'No coinciden' : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(onPressed: _guardar, child: const Text('Guardar')),
      ],
    );
  }
}

/// Cambiar el vehículo de un repartidor, eligiéndolo de la flota.
class _DialogoVehiculo extends StatefulWidget {
  const _DialogoVehiculo({required this.nombre, required this.actual, required this.ocupados});

  final String nombre;
  final String? actual;
  final Set<String> ocupados;

  @override
  State<_DialogoVehiculo> createState() => _DialogoVehiculoState();
}

class _DialogoVehiculoState extends State<_DialogoVehiculo> {
  late String? _vehiculo = widget.actual;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Vehículo de ${widget.nombre}'),
      content: SizedBox(
        width: 380,
        child: _SelectorVehiculo(
          valor: _vehiculo,
          ocupados: widget.ocupados,
          onChanged: (v) => setState(() => _vehiculo = v),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(
          onPressed: _vehiculo == null ? null : () => Navigator.pop(context, _vehiculo),
          child: const Text('Asignar'),
        ),
      ],
    );
  }
}
