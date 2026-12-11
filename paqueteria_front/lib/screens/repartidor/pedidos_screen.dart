import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/sesion.dart';
import '../../data/flota/models/flota.dart';
import '../../data/flota/service/flota_service.dart';
import '../../widgets/admin_layout.dart';
import '../../widgets/repartidor_top_bar.dart';

class RepartidorPedidosScreen extends StatefulWidget {
  const RepartidorPedidosScreen({super.key});

  @override
  State<RepartidorPedidosScreen> createState() =>
      _RepartidorPedidosScreenState();
}

class _RepartidorPedidosScreenState extends State<RepartidorPedidosScreen> {
  final FlotaService _service = FlotaService();
  Flota? _flota;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _cargarVehiculos();
  }

  Future<void> _cargarVehiculos() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final flota = await _service.obtenerFlota();
      if (mounted) setState(() => _flota = flota);
    } catch (error) {
      if (!mounted) return;
      _redirectIfUnauthorized(error);
      setState(() => _error = _errorMessage(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _errorMessage(Object error) {
    if (error is DioException) {
      final response = error.response?.data;
      if (response is Map) {
        final message = response['error'] ?? response['message'];
        if (message is String && message.isNotEmpty) return message;
      }
      if (error.response?.statusCode != null) {
        return 'Error HTTP ${error.response!.statusCode}.';
      }
      if (error.type == DioExceptionType.connectionError) {
        return 'No se pudo conectar con el servidor.';
      }
    }
    return error.toString();
  }

  /// Solo 401 (sesión vencida o inválida) cierra la sesión. Un 403 significa "tu rol no
  /// puede hacer esto": se muestra el mensaje y la sesión sigue.
  void _redirectIfUnauthorized(Object error) {
    if (error is DioException && error.response?.statusCode == 401) {
      Sesion.cerrar();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go('/login');
      });
    }
  }

  void _elegirVehiculo(Vehiculo vehicle) {
    context.go(
      '/repartidor/ruta/${Uri.encodeComponent(vehicle.clave)}?motor=dijkstra',
    );
  }

  @override
  Widget build(BuildContext context) {
    final vehicles = _flota?.vehiculos ?? const <Vehiculo>[];
    return Scaffold(
      backgroundColor: AdminLayout.canvas,
      body: Column(
        children: [
          const RepartidorTopBar(),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 680;
                return SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 18 : 32,
                    vertical: compact ? 24 : 30,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 960),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Elige el vehículo que manejarás',
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(
                                  color: const Color(0xFF171D3C),
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                          const SizedBox(height: 18),
                          if (_loading)
                            const SizedBox(
                              height: 280,
                              child: Center(child: CircularProgressIndicator()),
                            )
                          else if (_error != null)
                            _VehicleSelectionMessage(
                              message: _error!,
                              onRetry: _cargarVehiculos,
                            )
                          else if (vehicles.isEmpty)
                            const _VehicleSelectionMessage(
                              message: 'No hay vehículos disponibles.',
                            )
                          else
                            _VehicleSelectionTable(
                              vehicles: vehicles,
                              capacities: _flota!.capacidad,
                              compact: compact,
                              onSelect: _elegirVehiculo,
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _VehicleSelectionTable extends StatelessWidget {
  const _VehicleSelectionTable({
    required this.vehicles,
    required this.capacities,
    required this.compact,
    required this.onSelect,
  });

  final List<Vehiculo> vehicles;
  final Map<String, CapacidadTipoVehiculo> capacities;
  final bool compact;
  final ValueChanged<Vehiculo> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE1E6F2)),
      ),
      child: Column(
        children: [
          if (!compact) const _VehicleSelectionHeader(),
          for (var index = 0; index < vehicles.length; index++) ...[
            Material(
              color: Colors.white,
              child: InkWell(
                onTap: () => onSelect(vehicles[index]),
                child: compact
                    ? _CompactVehicleSelectionRow(
                        vehicle: vehicles[index],
                        capacity:
                            capacities[vehicles[index].tipo.toLowerCase()],
                      )
                    : _WideVehicleSelectionRow(
                        vehicle: vehicles[index],
                        capacity:
                            capacities[vehicles[index].tipo.toLowerCase()],
                      ),
              ),
            ),
            if (index != vehicles.length - 1)
              const Divider(height: 1, color: Color(0xFFE7EAF2)),
          ],
        ],
      ),
    );
  }
}

class _VehicleSelectionHeader extends StatelessWidget {
  const _VehicleSelectionHeader();

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      color: Color(0xFF687494),
      fontWeight: FontWeight.w600,
      fontSize: 13,
    );
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 24, vertical: 18),
      child: Row(
        children: [
          Expanded(flex: 4, child: Text('Vehículo', style: style)),
          Expanded(flex: 3, child: Text('ID', style: style)),
          Expanded(flex: 3, child: Text('Pedidos', style: style)),
          Expanded(flex: 2, child: Text('Estado', style: style)),
        ],
      ),
    );
  }
}

class _WideVehicleSelectionRow extends StatelessWidget {
  const _WideVehicleSelectionRow({
    required this.vehicle,
    required this.capacity,
  });

  final Vehiculo vehicle;
  final CapacidadTipoVehiculo? capacity;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Row(
              children: [
                _VehicleIcon(type: vehicle.tipo),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _vehicleLabel(vehicle.tipo),
                    style: const TextStyle(
                      color: Color(0xFF20284A),
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              vehicle.clave,
              style: const TextStyle(
                color: Color(0xFF20284A),
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              _ordersLabel(vehicle, capacity),
              style: const TextStyle(
                color: Color(0xFF20284A),
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Align(
              alignment: Alignment.centerLeft,
              child: _VehicleStatusBadge(status: vehicle.estado),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactVehicleSelectionRow extends StatelessWidget {
  const _CompactVehicleSelectionRow({
    required this.vehicle,
    required this.capacity,
  });

  final Vehiculo vehicle;
  final CapacidadTipoVehiculo? capacity;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      leading: _VehicleIcon(type: vehicle.tipo),
      title: Text(
        _vehicleLabel(vehicle.tipo),
        style: const TextStyle(
          color: Color(0xFF20284A),
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 7),
        child: Wrap(
          spacing: 14,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(vehicle.clave),
            Text(_ordersLabel(vehicle, capacity)),
            _VehicleStatusBadge(status: vehicle.estado),
          ],
        ),
      ),
      isThreeLine: true,
    );
  }
}

class _VehicleIcon extends StatelessWidget {
  const _VehicleIcon({required this.type});

  final String type;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: const Color(0xFFE9EDFF),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(_vehicleIcon(type), color: AdminLayout.blue, size: 20),
    );
  }
}

class _VehicleStatusBadge extends StatelessWidget {
  const _VehicleStatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final normalized = status.trim().toLowerCase().replaceAll(' ', '_');
    final (label, background, foreground) = switch (normalized) {
      'disponible' => (
        'Disponible',
        const Color(0xFFDDF5EB),
        const Color(0xFF087A50),
      ),
      'en_ruta' => (
        'En ruta',
        const Color(0xFFFFE3DF),
        const Color(0xFFC63827),
      ),
      'apartado' => (
        'Apartado',
        const Color(0xFFFFEBD6),
        const Color(0xFF9B5100),
      ),
      'mantenimiento' => (
        'Mantenimiento',
        const Color(0xFFE9ECF2),
        const Color(0xFF58627A),
      ),
      _ => (
        status.isEmpty ? 'Sin estado' : status,
        const Color(0xFFE9ECF2),
        const Color(0xFF58627A),
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 7, color: foreground),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: foreground,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _VehicleSelectionMessage extends StatelessWidget {
  const _VehicleSelectionMessage({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 240),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE1E6F2)),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(message, textAlign: TextAlign.center),
              if (onRetry != null) ...[
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Reintentar'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

String _ordersLabel(Vehiculo vehicle, CapacidadTipoVehiculo? capacity) {
  final current = vehicle.ocupacion?.pedidos ?? vehicle.paradas.length;
  final maximum = vehicle.ocupacion != null &&
          vehicle.ocupacion!.maxPedidos > 0
      ? vehicle.ocupacion!.maxPedidos
      : capacity?.pedidos;
  return maximum == null ? '$current' : '$current/$maximum';
}

String _vehicleLabel(String type) {
  switch (type.trim().toLowerCase()) {
    case 'moto':
      return 'Motocicleta';
    case 'camioneta':
      return 'Camioneta';
    case 'bicicleta':
      return 'Bicicleta';
    case 'dron':
      return 'Dron';
    default:
      return type;
  }
}

IconData _vehicleIcon(String type) {
  switch (type.trim().toLowerCase()) {
    case 'moto':
      return Icons.two_wheeler;
    case 'camioneta':
      return Icons.local_shipping_outlined;
    case 'bicicleta':
      return Icons.pedal_bike;
    case 'dron':
      return Icons.flight;
    default:
      return Icons.local_shipping_outlined;
  }
}
