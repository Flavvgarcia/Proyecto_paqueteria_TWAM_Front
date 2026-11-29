import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/operador_session.dart';
import '../../data/pedidos/models/pedido_detalle.dart';
import '../../data/pedidos/service/pedido_service.dart';
import '../../widgets/admin_layout.dart';
import '../../widgets/leaflet_map.dart';
import '../../widgets/repartidor_layout.dart';

class PedidoDetalleRepartidorScreen extends StatefulWidget {
  const PedidoDetalleRepartidorScreen({required this.folio, super.key});

  final String folio;

  @override
  State<PedidoDetalleRepartidorScreen> createState() =>
      _PedidoDetalleRepartidorScreenState();
}

class _PedidoDetalleRepartidorScreenState
    extends State<PedidoDetalleRepartidorScreen> {
  final PedidoService _service = PedidoService();
  PedidoDetalle? _detalle;
  String? _estadoActual;
  String? _error;
  String? _actionMessage;
  bool _loading = true;
  bool _updating = false;

  @override
  void initState() {
    super.initState();
    _cargarDetalle();
  }

  @override
  void didUpdateWidget(covariant PedidoDetalleRepartidorScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.folio != widget.folio) _cargarDetalle();
  }

  Future<void> _cargarDetalle() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final detalle = await _service.obtenerDetalle(widget.folio);
      if (!mounted) return;
      setState(() {
        _detalle = detalle;
        _estadoActual = detalle.estado;
      });
    } catch (error) {
      if (!mounted) return;
      _redirectIfUnauthorized(error);
      setState(() => _error = _errorMessage(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _cambiarEstado(String estado) async {
    if (_updating || !_permiteTransicion(estado)) return;
    setState(() {
      _updating = true;
      _actionMessage = null;
    });
    try {
      await _service.actualizarEstado(widget.folio, estado);
      if (!mounted) return;
      setState(() => _estadoActual = estado);

      try {
        final detalle = await _service.obtenerDetalle(widget.folio);
        if (mounted) {
          setState(() {
            _detalle = detalle;
            _estadoActual = detalle.estado;
          });
        }
      } catch (error) {
        if (!mounted) return;
        _redirectIfUnauthorized(error);
        setState(
          () => _actionMessage =
              'El estado se actualizó, pero no se pudieron recargar los detalles: '
              '${_errorMessage(error)}',
        );
      }
    } catch (error) {
      if (!mounted) return;
      _redirectIfUnauthorized(error);
      setState(() => _actionMessage = _errorMessage(error));
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  bool _permiteTransicion(String nuevoEstado) {
    switch (_normalizeStatus(_estadoActual ?? '')) {
      case 'registrado':
        return nuevoEstado == 'en_camino' || nuevoEstado == 'cancelado';
      case 'en_camino':
        return nuevoEstado == 'entregado' || nuevoEstado == 'cancelado';
      default:
        return false;
    }
  }

  bool _redirectIfUnauthorized(Object error) {
    if (error is! DioException || error.response?.statusCode != 403) {
      return false;
    }
    OperadorSession.end();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.go('/repartidor/login');
    });
    return true;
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

  @override
  Widget build(BuildContext context) {
    return RepartidorLayout(
      currentRoute: '/repartidor/pedidos',
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? _DetailError(message: _error!, onRetry: _cargarDetalle)
          : _detalle == null
          ? const Center(child: Text('No se encontró el pedido.'))
          : _buildContent(context, _detalle!),
    );
  }

  Widget _buildContent(BuildContext context, PedidoDetalle detalle) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 920;
        final mapCard = _MapCard(plan: detalle.plan, compact: compact);
        final rightColumn = Column(
          children: [
            _DetailsCard(
              detalle: detalle,
              estadoActual: _estadoActual ?? detalle.estado,
              updating: _updating,
              actionMessage: _actionMessage,
              onChangeState: _cambiarEstado,
            ),
            const SizedBox(height: 16),
            _VehicleCard(detalle: detalle),
          ],
        );

        return SingleChildScrollView(
          padding: EdgeInsets.all(compact ? 18 : 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextButton.icon(
                onPressed: () => context.go('/repartidor/pedidos'),
                icon: const Icon(Icons.arrow_back, size: 16),
                label: const Text('Volver a pedidos'),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF526080),
                  padding: EdgeInsets.zero,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 16,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Envío ${detalle.folio}',
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(
                              color: const Color(0xFF171D3C),
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_statusLabel(_estadoActual ?? detalle.estado)} · ${detalle.creadoEn}',
                        style: const TextStyle(
                          color: Color(0xFF687494),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  _PriorityBadge(priority: detalle.tarifa?.prioridad),
                ],
              ),
              const SizedBox(height: 20),
              if (compact)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [mapCard, const SizedBox(height: 16), rightColumn],
                )
              else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 11, child: mapCard),
                    const SizedBox(width: 16),
                    Expanded(flex: 10, child: rightColumn),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }
}

class _MapCard extends StatelessWidget {
  const _MapCard({required this.plan, required this.compact});

  final PlanPedido? plan;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return _DetailPanel(
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          height: compact ? 300 : 450,
          width: double.infinity,
          child: plan != null && plan!.tieneRuta
              ? LeafletMap(
                  origin: plan!.origen!,
                  destination: plan!.destino!,
                  route: plan!.trazo,
                )
              : const _MapUnavailable(),
        ),
      ),
    );
  }
}

class _DetailsCard extends StatelessWidget {
  const _DetailsCard({
    required this.detalle,
    required this.estadoActual,
    required this.updating,
    required this.actionMessage,
    required this.onChangeState,
  });

  final PedidoDetalle detalle;
  final String estadoActual;
  final bool updating;
  final String? actionMessage;
  final ValueChanged<String> onChangeState;

  @override
  Widget build(BuildContext context) {
    final normalizedStatus = _normalizeStatus(estadoActual);
    final isDelivered = normalizedStatus == 'entregado';
    final isCancelled = normalizedStatus == 'cancelado';
    final isFinal = isDelivered || isCancelled;

    return _DetailPanel(
      title: 'Detalles',
      child: Column(
        children: [
          _DetailValueRow(
            label: 'Clima',
            value: _WeatherBadge(clima: detalle.clima),
          ),
          const SizedBox(height: 10),
          _DetailValueRow(
            label: 'Distancia',
            value: Text(
              _formatNumber(detalle.plan?.kilometros, 'km'),
              style: const TextStyle(
                color: Color(0xFF20284A),
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 10),
          _DetailValueRow(
            label: 'Tiempo estimado',
            value: Text(
              _formatNumber(detalle.plan?.minutos, 'min'),
              style: const TextStyle(
                color: Color(0xFF20284A),
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 18),
          if (actionMessage != null) ...[
            _InlineError(message: actionMessage!),
            const SizedBox(height: 12),
          ],
          if (isFinal)
            _FinalStatusBanner(delivered: isDelivered)
          else
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 10,
              runSpacing: 10,
              children: [
                OutlinedButton.icon(
                  onPressed: updating ? null : () => onChangeState('cancelado'),
                  icon: const Icon(Icons.close, size: 17),
                  label: const Text('Cancelar'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFC63827),
                    side: const BorderSide(color: Color(0xFFFFB8AE)),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 13,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                ),
                FilledButton.icon(
                  onPressed: updating
                      ? null
                      : () => onChangeState(
                          normalizedStatus == 'registrado'
                              ? 'en_camino'
                              : 'entregado',
                        ),
                  icon: updating
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(
                          normalizedStatus == 'registrado'
                              ? Icons.local_shipping_outlined
                              : Icons.check,
                          size: 18,
                        ),
                  label: Text(
                    normalizedStatus == 'registrado'
                        ? 'En camino'
                        : 'Entregado',
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: normalizedStatus == 'registrado'
                        ? AdminLayout.blue
                        : const Color(0xFF087A50),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 13,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _VehicleCard extends StatelessWidget {
  const _VehicleCard({required this.detalle});

  final PedidoDetalle detalle;

  static const _vehicles = <(String, String)>[
    ('moto', 'Motocicleta'),
    ('camioneta', 'Camioneta'),
    ('bicicleta', 'Bicicleta'),
    ('dron', 'Dron'),
  ];

  @override
  Widget build(BuildContext context) {
    final selectedType = _normalizeVehicle(detalle.medio);
    final assignedVehicle = detalle.vehiculo?.trim();
    final hasAssignedVehicle =
        assignedVehicle != null && assignedVehicle.isNotEmpty;

    return _DetailPanel(
      title: 'Vehículo asignado',
      child: Column(
        children: [
          for (final vehicle in _vehicles) ...[
            _VehicleOption(
              type: vehicle.$1,
              label: vehicle.$2,
              selected: vehicle.$1 == selectedType,
              identifier: vehicle.$1 == selectedType && hasAssignedVehicle
                  ? assignedVehicle
                  : null,
              reason: vehicle.$1 == selectedType ? detalle.motivo : null,
            ),
            if (vehicle != _vehicles.last) const SizedBox(height: 8),
          ],
          if (!hasAssignedVehicle) ...[
            const SizedBox(height: 10),
            const Text(
              'Vehículo no asignado',
              style: TextStyle(
                color: Color(0xFF687494),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _VehicleOption extends StatelessWidget {
  const _VehicleOption({
    required this.type,
    required this.label,
    required this.selected,
    required this.identifier,
    required this.reason,
  });

  final String type;
  final String label;
  final bool selected;
  final String? identifier;
  final String? reason;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: selected ? const Color(0xFFE9EDFF) : Colors.white,
        border: Border.all(
          color: selected ? const Color(0xFF5065FF) : const Color(0xFFE1E6F2),
          width: selected ? 1.5 : 1,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            _vehicleIcon(type),
            color: selected ? AdminLayout.blue : const Color(0xFF687494),
            size: 20,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  identifier == null ? label : '$label · $identifier',
                  style: const TextStyle(
                    color: Color(0xFF20284A),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (reason != null && reason!.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    reason!,
                    style: const TextStyle(
                      color: Color(0xFF687494),
                      fontSize: 11,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (selected) ...[
            const SizedBox(width: 8),
            const _RecommendedBadge(),
          ],
        ],
      ),
    );
  }
}

class _RecommendedBadge extends StatelessWidget {
  const _RecommendedBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFD7E9FF),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.smart_toy_outlined, size: 14, color: Color(0xFF2857B2)),
          SizedBox(width: 5),
          Text(
            'Recomendado',
            style: TextStyle(
              color: Color(0xFF2857B2),
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailValueRow extends StatelessWidget {
  const _DetailValueRow({required this.label, required this.value});

  final String label;
  final Widget value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: Color(0xFF687494), fontSize: 12),
          ),
        ),
        value,
      ],
    );
  }
}

class _WeatherBadge extends StatelessWidget {
  const _WeatherBadge({required this.clima});

  final String clima;

  @override
  Widget build(BuildContext context) {
    final normalized = _normalizeStatus(clima);
    final (label, icon, background, foreground) = switch (normalized) {
      'lluvia' || 'rain' => (
        'Lluvia',
        Icons.water_drop,
        const Color(0xFFD7E9FF),
        const Color(0xFF2857B2),
      ),
      'despejado' || 'soleado' || 'clear' || 'sunny' => (
        'Despejado',
        Icons.wb_sunny,
        const Color(0xFFFFEBD6),
        const Color(0xFFD17700),
      ),
      'viento' || 'viento_fuerte' || 'wind' || 'strong_wind' => (
        'Viento fuerte',
        Icons.air,
        const Color(0xFFE8EBF0),
        const Color(0xFF5D6678),
      ),
      _ => (
        clima.isEmpty ? 'No disponible' : clima,
        Icons.cloud_outlined,
        const Color(0xFFE8EBF0),
        const Color(0xFF5D6678),
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: foreground),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: foreground,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _PriorityBadge extends StatelessWidget {
  const _PriorityBadge({required this.priority});

  final String? priority;

  @override
  Widget build(BuildContext context) {
    final normalized = priority?.trim().toLowerCase();
    final (label, background, foreground) = switch (normalized) {
      'mismo_dia' => (
        'Mismo día',
        const Color(0xFFFFE3DF),
        const Color(0xFFC63827),
      ),
      'express' => (
        'Express',
        const Color(0xFFFFF1CC),
        const Color(0xFF946200),
      ),
      'normal' => ('Normal', const Color(0xFFDDF5EB), const Color(0xFF087A50)),
      _ => ('Sin prioridad', const Color(0xFFE9ECF3), const Color(0xFF687494)),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _FinalStatusBanner extends StatelessWidget {
  const _FinalStatusBanner({required this.delivered});

  final bool delivered;

  @override
  Widget build(BuildContext context) {
    final color = delivered ? const Color(0xFF087A50) : const Color(0xFFC63827);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            delivered ? Icons.check : Icons.close,
            color: Colors.white,
            size: 22,
          ),
          const SizedBox(width: 9),
          Text(
            delivered ? 'Pedido entregado' : 'Pedido cancelado',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _MapUnavailable extends StatelessWidget {
  const _MapUnavailable();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Color(0xFFF0F2F7),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.map_outlined, size: 38, color: Color(0xFF8792AA)),
            SizedBox(height: 8),
            Text(
              'Mapa no disponible',
              style: TextStyle(
                color: Color(0xFF687494),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailPanel extends StatelessWidget {
  const _DetailPanel({
    required this.child,
    this.title,
    this.padding = const EdgeInsets.all(18),
  });

  final Widget child;
  final String? title;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE1E6F2)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: title == null
          ? child
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title!,
                  style: const TextStyle(
                    color: Color(0xFF20284A),
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                child,
              ],
            ),
    );
  }
}

class _DetailError extends StatelessWidget {
  const _DetailError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 42, color: Color(0xFFC63827)),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              children: [
                TextButton(
                  onPressed: () => context.go('/repartidor/pedidos'),
                  child: const Text('Volver a pedidos'),
                ),
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Reintentar'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFE3DF),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        message,
        style: const TextStyle(color: Color(0xFFC63827), fontSize: 12),
      ),
    );
  }
}

String _normalizeStatus(String value) =>
    value.trim().toLowerCase().replaceAll(' ', '_');

String _normalizeVehicle(String value) {
  switch (_normalizeStatus(value)) {
    case 'moto':
    case 'motocicleta':
      return 'moto';
    case 'camioneta':
      return 'camioneta';
    case 'bicicleta':
      return 'bicicleta';
    case 'dron':
      return 'dron';
    default:
      return '';
  }
}

IconData _vehicleIcon(String type) {
  switch (type) {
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

String _statusLabel(String status) {
  switch (_normalizeStatus(status)) {
    case 'registrado':
      return 'Registrado';
    case 'en_camino':
      return 'En camino';
    case 'entregado':
      return 'Entregado';
    case 'cancelado':
      return 'Cancelado';
    default:
      return status;
  }
}

String _formatNumber(num? value, String suffix) {
  if (value == null) return 'No disponible';
  final fixed = value.toDouble().toStringAsFixed(suffix == 'km' ? 1 : 0);
  final formatted = fixed.endsWith('.0')
      ? fixed.substring(0, fixed.length - 2)
      : fixed;
  return '$formatted $suffix';
}
