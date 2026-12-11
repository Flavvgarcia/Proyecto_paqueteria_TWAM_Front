import 'package:go_router/go_router.dart';

import '../core/operador_session.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/repartidor_login_screen.dart';
import '../screens/admin/dashboard_screen.dart';
import '../screens/admin/envios_screen.dart';
import '../screens/admin/flota_screen.dart';
import '../screens/admin/pedido_detalle_screen.dart';
import '../screens/repartidor/pedidos_screen.dart';
import '../screens/repartidor/ruta_repartidor_screen.dart';
import '../widgets/admin_assistant_shell.dart';

// Creamos una instancia global de GoRouter
final GoRouter appRouter = GoRouter(
  initialLocation: '/login', // Ruta con la que arranca la app
  redirect: (context, state) {
    final path = state.uri.path;
    final isCourierLogin = path == '/repartidor/login';
    final isCourierArea =
        path == '/repartidor/pedidos' || path.startsWith('/repartidor/ruta/');
    if (isCourierArea && !OperadorSession.isAuthenticated) {
      return '/repartidor/login';
    }
    if (isCourierLogin && OperadorSession.isAuthenticated) {
      return '/repartidor/pedidos';
    }
    return null;
  },
  routes: [
    GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
    GoRoute(
      path: '/repartidor/login',
      builder: (context, state) => const RepartidorLoginScreen(),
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
          path: '/envios/:folio',
          builder: (context, state) =>
              PedidoDetalleScreen(folio: state.pathParameters['folio']!),
        ),
      ],
    ),
  ],
);
