import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/operador_session.dart';
import '../../data/flota/models/flota.dart';
import '../../data/flota/service/flota_service.dart';
import '../../widgets/admin_layout.dart';
import '../../widgets/repartidor_layout.dart';

class FlotaRepartidorScreen extends StatefulWidget {
  const FlotaRepartidorScreen({super.key});

  @override
  State<FlotaRepartidorScreen> createState() => _FlotaRepartidorScreenState();
}

class _FlotaRepartidorScreenState extends State<FlotaRepartidorScreen> {
  final FlotaService _service = FlotaService();
  Flota? _flota;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final flota = await _service.obtenerFlota();
      if (mounted) setState(() => _flota = flota);
    } catch (error) {
      if (!mounted) return;
      if (error is DioException && error.response?.statusCode == 403) {
        OperadorSession.end();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            context.go('/repartidor/login');
          }
        });
        setState(() => _error = 'La sesión ya no es válida.');
      } else if (error is DioException && error.response?.statusCode != null) {
        setState(() => _error = 'Error HTTP ${error.response!.statusCode}.');
      } else {
        setState(() => _error = 'No se pudo cargar la flota: $error');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RepartidorLayout(
      currentRoute: '/repartidor/flota',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 760;
          final flota = _flota;
          return SingleChildScrollView(
            padding: EdgeInsets.all(compact ? 18 : 32),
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
                            'Flota',
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(
                                  color: const Color(0xFF171D3C),
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${flota?.vehiculos.length ?? 0} vehículos registrados',
                            style: const TextStyle(
                              color: Color(0xFF687494),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Actualizar flota',
                      onPressed: _loading ? null : _cargar,
                      icon: const Icon(Icons.refresh),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                if (_loading)
                  const SizedBox(
                    height: 260,
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_error != null)
                  _FlotaMessage(message: _error!, onRetry: _cargar)
                else if (flota == null || flota.vehiculos.isEmpty)
                  const _FlotaMessage(message: 'No hay vehículos registrados.')
                else
                  Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: const Color(0xFFE1E6F2)),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        for (var index = 0;
                            index < flota.vehiculos.length;
                            index++) ...[
                          Material(
                            color: Colors.white,
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 6,
                              ),
                              leading: const CircleAvatar(
                                backgroundColor: Color(0xFFE9EDFF),
                                child: Icon(
                                  Icons.local_shipping_outlined,
                                  color: AdminLayout.blue,
                                ),
                              ),
                              title: Text(
                                flota.vehiculos[index].clave,
                                style: const TextStyle(
                                  color: Color(0xFF20284A),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                '${_vehicleName(flota.vehiculos[index].tipo)} · '
                                '${_statusName(flota.vehiculos[index].estado)}'
                                '${flota.vehiculos[index].folio == null ? '' : ' · ${flota.vehiculos[index].folio}'}',
                              ),
                            ),
                          ),
                          if (index != flota.vehiculos.length - 1)
                            const Divider(
                              height: 1,
                              color: Color(0xFFE7EAF2),
                            ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _FlotaMessage extends StatelessWidget {
  const _FlotaMessage({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 240),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE1E6F2)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(message, textAlign: TextAlign.center),
          if (onRetry != null)
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
        ],
      ),
    );
  }
}

String _vehicleName(String value) {
  switch (value) {
    case 'moto':
      return 'Motocicleta';
    case 'camioneta':
      return 'Camioneta';
    case 'bicicleta':
      return 'Bicicleta';
    case 'dron':
      return 'Dron';
    default:
      return value;
  }
}

String _statusName(String value) {
  switch (value) {
    case 'en_ruta':
      return 'En ruta';
    case 'apartado':
      return 'Apartado';
    case 'mantenimiento':
      return 'Mantenimiento';
    case 'disponible':
      return 'Disponible';
    default:
      return value;
  }
}
