import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/flota/models/flota.dart';
import '../../data/flota/service/flota_service.dart';
import '../../core/tema.dart';
import '../../widgets/admin_layout.dart';

class FlotaScreen extends StatefulWidget {
  const FlotaScreen({super.key});

  @override
  State<FlotaScreen> createState() => _FlotaScreenState();
}

class _FlotaScreenState extends State<FlotaScreen> {
  final FlotaService _service = FlotaService();
  Flota? _flota;
  bool _loading = true;
  String? _error;
  String _selectedStatus = 'todos';

  Future<void> _cargarFlota() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final flota = await _service.obtenerFlota();
      if (!mounted) return;
      setState(() => _flota = flota);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = _errorMessage(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _errorMessage(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['message'] is String) {
        return data['message'] as String;
      }
      if (error.response?.statusCode != null) {
        return 'Error HTTP ${error.response!.statusCode}';
      }
      if (error.type == DioExceptionType.connectionError) {
        return 'No se pudo conectar con el servidor: ${error.message}';
      }
    }
    return error.toString();
  }

  List<Vehiculo> _filtrarVehiculos(Flota flota) {
    if (_selectedStatus == 'todos') return flota.vehiculos;
    return flota.vehiculos
        .where(
          (vehiculo) => _normalizarEstado(vehiculo.estado) == _selectedStatus,
        )
        .toList();
  }

  int _contarEstado(Flota flota, String estado) {
    if (estado == 'todos') {
      final totalFromSummary = flota.resumen.values.fold<int>(
        0,
        (total, summary) => total + summary.total,
      );
      return totalFromSummary == 0 ? flota.vehiculos.length : totalFromSummary;
    }
    return flota.vehiculos
        .where((vehiculo) => _normalizarEstado(vehiculo.estado) == estado)
        .length;
  }

  String _normalizarEstado(String estado) =>
      estado.trim().toLowerCase().replaceAll(' ', '_');

  List<(String, String)> _filtros(Flota flota) {
    final filters = <(String, String)>[
      ('todos', 'Todos'),
      ('disponible', 'Disponibles'),
      ('en_ruta', 'En ruta'),
      ('apartado', 'Apartado'),
    ];
    if (_contarEstado(flota, 'mantenimiento') > 0) {
      filters.add(('mantenimiento', 'Mantenimiento'));
    }
    return filters;
  }

  @override
  void initState() {
    super.initState();
    _cargarFlota();
  }

  @override
  Widget build(BuildContext context) {
    return AdminLayout(
      currentRoute: '/flota',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 760;
          final flota = _flota;
          final vehiculos = flota == null
              ? const <Vehiculo>[]
              : _filtrarVehiculos(flota);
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
                            'Flota (Vehículos)',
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
                      onPressed: _loading ? null : _cargarFlota,
                      icon: const Icon(Icons.refresh),
                    ),
                  ],
                ),
                if (flota != null && flota.vehiculos.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  _ResumenFlota(flota: flota),
                ],
                const SizedBox(height: 22),
                if (flota != null)
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      for (final (value, label) in _filtros(flota))
                        _FleetFilterChip(
                          label: '$label ${_contarEstado(flota, value)}',
                          selected: _selectedStatus == value,
                          onSelected: () =>
                              setState(() => _selectedStatus = value),
                        ),
                    ],
                  ),
                const SizedBox(height: 18),
                if (_loading)
                  const SizedBox(
                    height: 300,
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_error != null)
                  _FleetMessage(
                    icon: Icons.cloud_off_outlined,
                    message: _error!,
                    action: TextButton.icon(
                      onPressed: _cargarFlota,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Reintentar'),
                    ),
                  )
                else if (flota == null || flota.vehiculos.isEmpty)
                  const _FleetMessage(
                    icon: Icons.local_shipping_outlined,
                    message: 'No hay vehículos registrados',
                  )
                else if (vehiculos.isEmpty)
                  const _FleetMessage(
                    icon: Icons.filter_alt_off_outlined,
                    message: 'No hay vehículos en este estado',
                  )
                else
                  _GrillaVehiculos(
                    vehiculos: vehiculos,
                    capacidades: flota.capacidad,
                  ),
                if (!_loading && _error == null && flota != null) ...[
                  const SizedBox(height: 14),
                  Text(
                    'Mostrando ${vehiculos.length} de ${flota.vehiculos.length} vehículos',
                    style: const TextStyle(
                      color: Color(0xFF687494),
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _FleetFilterChip extends StatelessWidget {
  const _FleetFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => onSelected(),
      selectedColor: AdminLayout.blue,
      backgroundColor: Colors.white,
      side: BorderSide(
        color: selected ? AdminLayout.blue : const Color(0xFFE1E6F2),
      ),
      labelStyle: TextStyle(
        color: selected ? Colors.white : const Color(0xFF20284A),
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        fontSize: 14,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
    );
  }
}

/// Arriba de la flota: cuántos vehículos hay de cada tipo y en qué están, y cuántos pedidos
/// junta cada vehículo en uso (la consolidación). Antes vivía al fondo del dashboard.
class _ResumenFlota extends StatelessWidget {
  const _ResumenFlota({required this.flota});

  final Flota flota;

  @override
  Widget build(BuildContext context) {
    final enUso = flota.vehiculos.where((v) => (v.ocupacion?.pedidos ?? v.paradas.length) > 0).toList();
    final pedidosEnUso = enUso.fold<int>(0, (t, v) => t + (v.ocupacion?.pedidos ?? v.paradas.length));
    final consolidacion = enUso.isEmpty ? null : pedidosEnUso / enUso.length;
    final tipos = flota.resumen.entries.toList()..sort((a, b) => a.key.compareTo(b.key));
    return LayoutBuilder(
      builder: (context, constraints) {
        final columnas = constraints.maxWidth >= 1100
            ? 5
            : constraints.maxWidth >= 700
            ? 3
            : 2;
        final ancho = (constraints.maxWidth - 14 * (columnas - 1)) / columnas;
        return Wrap(
          spacing: 14,
          runSpacing: 14,
          children: [
            SizedBox(
              width: ancho,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Tema.marino, borderRadius: BorderRadius.circular(Tema.radio)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Consolidación', style: TextStyle(color: Color(0xFFB7C4D8), fontSize: 12, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Text(
                      consolidacion == null ? '—' : formatoNumero(consolidacion),
                      style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      'pedidos por vehículo en uso (${enUso.length} en uso)',
                      style: const TextStyle(color: Color(0xFFDCE5F2), fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
            for (final t in tipos)
              SizedBox(width: ancho, child: _TarjetaTipo(tipo: t.key, resumen: t.value)),
          ],
        );
      },
    );
  }
}

class _TarjetaTipo extends StatelessWidget {
  const _TarjetaTipo({required this.tipo, required this.resumen});

  final String tipo;
  final ResumenTipoVehiculo resumen;

  @override
  Widget build(BuildContext context) {
    final total = resumen.total == 0 ? 1 : resumen.total;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: Tema.cajaTarjeta(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(iconoMedio(tipo), size: 18, color: Tema.azul),
              const SizedBox(width: 8),
              Expanded(child: Text(nombreMedio(tipo), style: Tema.tituloTarjeta)),
              Text('${resumen.total}', style: const TextStyle(color: Tema.texto, fontWeight: FontWeight.w800, fontSize: 18)),
            ],
          ),
          const SizedBox(height: 10),
          // Barra apilada: disponibles / apartados / en ruta / mantenimiento.
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 8,
              child: Row(
                children: [
                  if (resumen.disponible > 0) Expanded(flex: resumen.disponible, child: const ColoredBox(color: Tema.bien)),
                  if (resumen.apartado > 0) Expanded(flex: resumen.apartado, child: const ColoredBox(color: Color(0xFFE0A23B))),
                  if (resumen.enRuta > 0) Expanded(flex: resumen.enRuta, child: const ColoredBox(color: Tema.azul)),
                  if (resumen.mantenimiento > 0) Expanded(flex: resumen.mantenimiento, child: const ColoredBox(color: Tema.textoSuave)),
                  if (resumen.disponible + resumen.apartado + resumen.enRuta + resumen.mantenimiento == 0)
                    Expanded(flex: total, child: const ColoredBox(color: Tema.suave)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${resumen.disponible} libres · ${resumen.apartado} apartados · ${resumen.enRuta} en ruta',
            style: Tema.etiqueta,
          ),
          Text('${resumen.pedidos} pedidos a bordo', style: Tema.etiqueta),
        ],
      ),
    );
  }
}

/// Cada vehículo como tarjeta: qué es, en qué estado está y cuánto lleva (peso, volumen y
/// pedidos contra su capacidad). Clic: los pedidos que lleva.
class _GrillaVehiculos extends StatelessWidget {
  const _GrillaVehiculos({required this.vehiculos, required this.capacidades});

  final List<Vehiculo> vehiculos;
  final Map<String, CapacidadTipoVehiculo> capacidades;

  @override
  Widget build(BuildContext context) {
    final ordenados = [...vehiculos]..sort((a, b) => a.clave.compareTo(b.clave));
    return LayoutBuilder(
      builder: (context, constraints) {
        final columnas = constraints.maxWidth >= 1100
            ? 4
            : constraints.maxWidth >= 760
            ? 3
            : constraints.maxWidth >= 480
            ? 2
            : 1;
        final ancho = (constraints.maxWidth - 14 * (columnas - 1)) / columnas;
        return Wrap(
          spacing: 14,
          runSpacing: 14,
          children: [
            for (final v in ordenados)
              SizedBox(
                width: ancho,
                child: _TarjetaVehiculo(vehicle: v, capacidad: capacidades[_normalizeType(v.tipo)]),
              ),
          ],
        );
      },
    );
  }
}

class _TarjetaVehiculo extends StatelessWidget {
  const _TarjetaVehiculo({required this.vehicle, required this.capacidad});

  final Vehiculo vehicle;
  final CapacidadTipoVehiculo? capacidad;

  @override
  Widget build(BuildContext context) {
    final o = vehicle.ocupacion;
    final maxKg = o != null && o.maxKg > 0 ? o.maxKg : capacidad?.kg;
    final maxL = o != null && o.maxLitros > 0 ? o.maxLitros : capacidad?.litros;
    final maxP = o != null && o.maxPedidos > 0 ? o.maxPedidos : capacidad?.pedidos;
    final pedidos = o?.pedidos ?? vehicle.paradas.length;
    return Material(
      color: Tema.tarjeta,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Tema.radio),
        side: const BorderSide(color: Tema.borde),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _showVehicleOrders(context, vehicle, capacidad),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _VehicleIcon(type: vehicle.tipo),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(vehicle.clave, style: const TextStyle(color: Tema.texto, fontWeight: FontWeight.w800, fontSize: 15)),
                        Text(_vehicleLabel(vehicle.tipo), style: Tema.etiqueta),
                      ],
                    ),
                  ),
                  _VehicleStatusBadge(status: vehicle.estado),
                ],
              ),
              const SizedBox(height: 14),
              _BarraCarga(etiqueta: 'Peso', valor: o?.kg ?? 0, maximo: maxKg, unidad: 'kg'),
              _BarraCarga(etiqueta: 'Volumen', valor: o?.litros ?? 0, maximo: maxL, unidad: 'L'),
              _BarraCarga(etiqueta: 'Pedidos', valor: pedidos, maximo: maxP, unidad: ''),
              const SizedBox(height: 6),
              Row(
                children: [
                  Text(
                    pedidos == 0 ? 'Sin pedidos' : 'Ver sus $pedidos pedidos',
                    style: TextStyle(
                      color: pedidos == 0 ? Tema.textoSuave : Tema.azul,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (pedidos > 0) const Icon(Icons.chevron_right, size: 16, color: Tema.azul),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BarraCarga extends StatelessWidget {
  const _BarraCarga({required this.etiqueta, required this.valor, required this.maximo, required this.unidad});

  final String etiqueta;
  final num valor;
  final num? maximo;
  final String unidad;

  @override
  Widget build(BuildContext context) {
    final max = maximo;
    final fraccion = max == null || max <= 0 ? 0.0 : (valor / max).clamp(0, 1).toDouble();
    final color = fraccion >= 0.9 ? Tema.mal : fraccion >= 0.6 ? const Color(0xFFE0A23B) : Tema.bien;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(width: 58, child: Text(etiqueta, style: Tema.etiqueta)),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: fraccion,
                minHeight: 7,
                backgroundColor: Tema.suave,
                color: color,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 74,
            child: Text(
              max == null ? '—' : '${_formatNumber(valor)}/${_formatNumber(max)}${unidad.isEmpty ? '' : ' $unidad'}',
              textAlign: TextAlign.right,
              style: Tema.etiqueta,
            ),
          ),
        ],
      ),
    );
  }
}

class _VehicleIcon extends StatelessWidget {
  const _VehicleIcon({required this.type});

  final String type;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: const Color(0xFFE9EDFF),
        borderRadius: BorderRadius.circular(11),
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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

class _FleetMessage extends StatelessWidget {
  const _FleetMessage({required this.icon, required this.message, this.action});

  final IconData icon;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 250),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE1E6F2)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 42, color: const Color(0xFF8290AF)),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(message, textAlign: TextAlign.center),
          ),
          if (action != null) ...[const SizedBox(height: 8), action!],
        ],
      ),
    );
  }
}

IconData _vehicleIcon(String type) {
  switch (type.trim().toLowerCase()) {
    case 'moto':
      return Icons.two_wheeler;
    case 'bicicleta':
      return Icons.pedal_bike;
    case 'camioneta':
      return Icons.local_shipping_outlined;
    case 'dron':
      return Icons.flight;
    default:
      return Icons.directions_transit;
  }
}

String _vehicleLabel(String type) {
  switch (type.trim().toLowerCase()) {
    case 'moto':
      return 'Motocicleta';
    case 'bicicleta':
      return 'Bicicleta';
    case 'camioneta':
      return 'Camioneta';
    case 'dron':
      return 'Dron';
    default:
      return type;
  }
}

String _normalizeType(String type) => type.trim().toLowerCase();

String _formatNumber(num number) {
  final value = number.toDouble();
  return value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toString();
}

Future<void> _showVehicleOrders(
  BuildContext context,
  Vehiculo vehicle,
  CapacidadTipoVehiculo? capacity,
) async {
  await showDialog<void>(
    context: context,
    builder: (context) =>
        _VehicleOrdersDialog(vehicle: vehicle, capacity: capacity),
  );
}

class _VehicleOrdersDialog extends StatelessWidget {
  const _VehicleOrdersDialog({required this.vehicle, required this.capacity});

  final Vehiculo vehicle;
  final CapacidadTipoVehiculo? capacity;

  @override
  Widget build(BuildContext context) {
    final occupancy = vehicle.ocupacion;
    final maxOrders = occupancy != null && occupancy.maxPedidos > 0
        ? occupancy.maxPedidos
        : capacity?.pedidos;
    final maxKg = occupancy != null && occupancy.maxKg > 0
        ? occupancy.maxKg
        : capacity?.kg;
    final maxLiters = occupancy != null && occupancy.maxLitros > 0
        ? occupancy.maxLitros
        : capacity?.litros;
    final actualOrders = occupancy?.pedidos ?? vehicle.paradas.length;
    final actualKg =
        occupancy?.kg ??
        vehicle.paradas.fold<num>(0, (total, stop) => total + stop.kg);
    final actualLiters =
        occupancy?.litros ??
        vehicle.paradas.fold<num>(0, (total, stop) => total + stop.litros);
    final screenSize = MediaQuery.sizeOf(context);

    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 720,
          maxHeight: screenSize.height * .88,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 22, 24, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                children: [
                  Text(
                    'Pedidos de ${vehicle.clave}',
                    style: const TextStyle(
                      color: Color(0xFF171D3C),
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    _vehicleLabel(vehicle.tipo),
                    style: const TextStyle(
                      color: Color(0xFF20284A),
                      fontSize: 15,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                '${_formatNumber(actualOrders)} de ${maxOrders == null ? '—' : _formatNumber(maxOrders)} pedidos'
                ' · ${_formatNumber(actualKg)} de ${maxKg == null ? '—' : _formatNumber(maxKg)} kg'
                ' · ${_formatNumber(actualLiters)} de ${maxLiters == null ? '—' : _formatNumber(maxLiters)} L',
                style: const TextStyle(color: Color(0xFF20284A), fontSize: 14),
              ),
              const SizedBox(height: 14),
              const Divider(height: 1, color: Color(0xFFE1E6F2)),
              const SizedBox(height: 16),
              Flexible(
                child: vehicle.paradas.isEmpty
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Text(
                            'Este vehículo no tiene pedidos asignados.',
                            style: TextStyle(color: Color(0xFF687494)),
                          ),
                        ),
                      )
                    : SingleChildScrollView(
                        child: Column(
                          children: [
                            for (
                              var index = 0;
                              index < vehicle.paradas.length;
                              index++
                            ) ...[
                              _VehicleOrderCard(stop: vehicle.paradas[index]),
                              if (index != vehicle.paradas.length - 1)
                                const SizedBox(height: 10),
                            ],
                          ],
                        ),
                      ),
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF20284A),
                    side: const BorderSide(color: Color(0xFFDCE1F2)),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Cerrar',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VehicleOrderCard extends StatelessWidget {
  const _VehicleOrderCard({required this.stop});

  final ParadaVehiculo stop;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE1E6F2)),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  stop.folio,
                  style: const TextStyle(
                    color: Color(0xFF171D3C),
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              TextButton(
                onPressed: () =>
                    context.go('/envios/${Uri.encodeComponent(stop.folio)}'),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF171D3C),
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  textStyle: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                    decoration: TextDecoration.underline,
                  ),
                ),
                child: const Text('Ir al pedido'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 1,
                child: _OrderValue(
                  label: 'Peso (kg)',
                  value: _formatNumber(stop.kg),
                ),
              ),
              Expanded(
                flex: 2,
                child: _OrderValue(
                  label: 'Minutos acumulados',
                  value: stop.minAcumulado == null
                      ? '—'
                      : '${_formatNumber(stop.minAcumulado!)} min',
                ),
              ),
              Expanded(
                flex: 1,
                child: _OrderValue(label: 'Orden', value: '${stop.orden}'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OrderValue extends StatelessWidget {
  const _OrderValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF171D3C),
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(color: Color(0xFF20284A), fontSize: 14),
        ),
      ],
    );
  }
}
