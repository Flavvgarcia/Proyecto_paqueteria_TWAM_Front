import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'core/api_client.dart';
import 'core/sesion.dart';
import 'data/auth/service/auth_service.dart';
import 'routes/app_routes.dart'; // Importar el router

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');
  ApiClient.validateConfiguration();
  _cerrarSesionSiExpira();
  // Antes de dibujar: si había una sesión guardada (p. ej. después de F5), se recupera.
  // Así el router ya sabe quién es y no lo manda al login de más.
  await AuthService().restaurarSesion();
  runApp(const PaqueteriaApp());
}

/// Si cualquier petición responde 401 (sesión vencida o inválida), se cierra la sesión y se
/// regresa al login. Un 403 NO cierra la sesión: significa "tu rol no puede hacer esto".
void _cerrarSesionSiExpira() {
  ApiClient.dio.interceptors.add(
    InterceptorsWrapper(
      onError: (error, handler) {
        final esLogin = error.requestOptions.path.startsWith('/auth/');
        if (error.response?.statusCode == 401 && !esLogin && Sesion.iniciada) {
          Sesion.cerrar();
          appRouter.go('/login');
        }
        handler.next(error);
      },
    ),
  );
}

class PaqueteriaApp extends StatelessWidget {
  const PaqueteriaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Llevo',
      routerConfig: appRouter, // Usar la configuración del router
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
    );
  }
}
