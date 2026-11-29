import 'package:go_router/go_router.dart';

import '../core/operador_session.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/repartidor_login_screen.dart';
import '../screens/admin/dashboard_screen.dart';
import '../screens/admin/envios_screen.dart';
import '../screens/admin/flota_screen.dart';
import '../screens/admin/pedido_detalle_screen.dart';
import '../screens/repartidor/flota_repartidor_screen.dart';
import '../screens/repartidor/pedido_detalle_repartidor_screen.dart';
import '../screens/repartidor/pedidos_screen.dart';

// Creamos una instancia global de GoRouter
final GoRouter appRouter = GoRouter(
  initialLocation: '/login', // Ruta con la que arranca la app
  redirect: (context, state) {
    final path = state.uri.path;
    final isCourierLogin = path == '/repartidor/login';
    final isCourierArea = path == '/repartidor/pedidos' ||
        path == '/repartidor/flota' ||
        path.startsWith('/repartidor/pedidos/');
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
      path: '/repartidor/flota',
      builder: (context, state) => const FlotaRepartidorScreen(),
    ),
    GoRoute(
      path: '/repartidor/pedidos/:folio',
      builder: (context, state) => PedidoDetalleRepartidorScreen(
        folio: state.pathParameters['folio']!,
      ),
    ),
    GoRoute(
      path: '/dashboard',
      builder: (context, state) => const DashboardScreen(),
    ),
    GoRoute(path: '/envios', builder: (context, state) => const EnviosScreen()),
    GoRoute(path: '/flota', builder: (context, state) => const FlotaScreen()),
    GoRoute(
      path: '/envios/:folio',
      builder: (context, state) =>
          PedidoDetalleScreen(folio: state.pathParameters['folio']!),
    ),
  ],
);
