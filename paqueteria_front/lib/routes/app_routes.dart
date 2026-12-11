import 'package:go_router/go_router.dart';

import '../core/sesion.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/repartidor_login_screen.dart';
import '../screens/admin/dashboard_screen.dart';
import '../screens/admin/envios_screen.dart';
import '../screens/admin/flota_screen.dart';
import '../screens/admin/pedido_detalle_screen.dart';
import '../screens/admin/sistema_screen.dart';
import '../screens/cliente/mis_pedidos_screen.dart';
import '../screens/cliente/seguimiento_screen.dart';
import '../screens/repartidor/pedidos_screen.dart';
import '../screens/repartidor/ruta_repartidor_screen.dart';
import '../widgets/admin_assistant_shell.dart';

// Creamos una instancia global de GoRouter
final GoRouter appRouter = GoRouter(
  initialLocation: '/login', // Ruta con la que arranca la app
  // Quién puede entrar a dónde. El backend vuelve a revisar cada petición; esto solo evita
  // mostrar pantallas que el rol no puede usar.
  redirect: (context, state) => _redirigir(state.uri.path),
  routes: [
    GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
    GoRoute(
      path: '/repartidor/login',
      builder: (context, state) => const RepartidorLoginScreen(),
    ),
    GoRoute(
      path: '/mis-pedidos',
      builder: (context, state) => const MisPedidosScreen(),
    ),
    GoRoute(
      path: '/seguimiento/:folio',
      builder: (context, state) =>
          SeguimientoScreen(folio: state.pathParameters['folio']!),
    ),
    GoRoute(
      path: '/repartidor/pedidos',
      builder: (context, state) => const RepartidorPedidosScreen(),
    ),
    GoRoute(
      path: '/repartidor/ruta/:vehiculoId',
      builder: (context, state) => RutaRepartidorScreen(
        vehiculoId: state.pathParameters['vehiculoId']!,
        initialMotor: state.uri.queryParameters['motor'] ?? 'dijkstra',
      ),
    ),
    ShellRoute(
      builder: (context, state, child) {
        final pathSegments = state.uri.pathSegments;
        final detailFolio =
            pathSegments.length == 2 && pathSegments.first == 'envios'
            ? pathSegments.last
            : null;
        return AdminAssistantShell(detailFolio: detailFolio, child: child);
      },
      routes: [
        GoRoute(
          path: '/dashboard',
          builder: (context, state) => const DashboardScreen(),
        ),
        GoRoute(
          path: '/envios',
          builder: (context, state) => const EnviosScreen(),
        ),
        GoRoute(
          path: '/flota',
          builder: (context, state) => const FlotaScreen(),
        ),
        GoRoute(
          path: '/sistema',
          builder: (context, state) => const SistemaScreen(),
        ),
        GoRoute(
          path: '/envios/:folio',
          builder: (context, state) =>
              PedidoDetalleScreen(folio: state.pathParameters['folio']!),
        ),
      ],
    ),
  ],
);

const _publicas = {'/login', '/repartidor/login'};

bool _esAreaAdmin(String path) =>
    path == '/dashboard' ||
    path == '/flota' ||
    path == '/sistema' ||
    path == '/envios' ||
    path.startsWith('/envios/') ||
    path == '/repartidor/pedidos'; // elegir cualquier vehículo: solo el admin

String? _redirigir(String path) {
  final usuario = Sesion.usuario;
  if (usuario == null) {
    return _publicas.contains(path) ? null : '/login';
  }
  // Con sesión, el login ya no tiene caso: a su pantalla de inicio.
  final inicio = Uri.parse(usuario.inicio).path;
  if (_publicas.contains(path)) return usuario.inicio;
  if (_esAreaAdmin(path)) {
    return usuario.esAdmin || path == inicio ? null : usuario.inicio;
  }
  if (path.startsWith('/repartidor/ruta/')) {
    if (usuario.esAdmin) return null;
    final vehiculo = Uri.decodeComponent(
      path.substring('/repartidor/ruta/'.length),
    );
    final esSuyo = usuario.esRepartidor && usuario.vehiculo == vehiculo;
    return esSuyo ? null : usuario.inicio;
  }
  if (path == '/mis-pedidos') {
    return usuario.esCliente || path == inicio ? null : usuario.inicio;
  }
  return null;
}
