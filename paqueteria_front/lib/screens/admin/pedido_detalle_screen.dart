import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/auth/service/auth_service.dart';
import '../../data/pedidos/models/pedido_detalle.dart';
import '../../data/pedidos/service/pedido_service.dart';
import '../../widgets/admin_layout.dart';
import '../../widgets/leaflet_map.dart';

class PedidoDetalleScreen extends StatefulWidget {
  const PedidoDetalleScreen({required this.folio, super.key});

  final String folio;

  @override
  State<PedidoDetalleScreen> createState() => _PedidoDetalleScreenState();
}

class _PedidoDetalleScreenState extends State<PedidoDetalleScreen> {
  final PedidoService _service = PedidoService();
  late Future<PedidoDetalle> _detalleFuture;
  bool _cambiando = false;

  @override
  void initState() {
    super.initState();
    _detalleFuture = _service.obtenerDetalle(widget.folio);
  }

  @override
  void didUpdateWidget(covariant PedidoDetalleScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.folio != widget.folio) {
      _detalleFuture = _service.obtenerDetalle(widget.folio);
    }
  }

  void _reintentar() {
    setState(() {
      _detalleFuture = _service.obtenerDetalle(widget.folio);
    });
  }

  /// Cambia el estado con PATCH /pedidos/<folio> (con la sesión del admin) y recarga.
  Future<void> _cambiarEstado(String folio, String nuevo) async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_accionLabel(nuevo)),
        content: Text(
          nuevo == 'en_camino'
              ? '¿Despachar el pedido $folio? Sale su vehículo completo: '
                    'todos los pedidos que lleva pasan a «en camino».'
              : '¿Confirmas ${_accionLabel(nuevo).toLowerCase()} el pedido $folio?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Volver'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: _accionColor(nuevo),
            ),
            child: Text(_accionLabel(nuevo)),
          ),
        ],
      ),
    );
    if (confirmado != true || !mounted) return;
    setState(() => _cambiando = true);
    try {
      await _service.actualizarEstado(folio, nuevo);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Pedido $folio: ${_statusLabel(nuevo)}')),
      );
      _reintentar();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(mensajeDeError(error))));
    } finally {
      if (mounted) setState(() => _cambiando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminLayout(
      currentRoute: '/envios',
      child: FutureBuilder<PedidoDetalle>(
        future: _detalleFuture,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _DetalleError(
              message: _errorMessage(snapshot.error!),
              onRetry: _reintentar,
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return _DetalleContent(
            detalle: snapshot.data!,
            cambiando: _cambiando,
            onCambiarEstado: (nuevo) =>
                _cambiarEstado(snapshot.data!.folio, nuevo),
          );
        },
      ),
    );
  }

  String _errorMessage(Object error) {
    if (error is DioException && error.response?.statusCode != null) {
      return 'No se pudo cargar el pedido ${widget.folio} '
          '(HTTP ${error.response!.statusCode}).';
    }
    if (error is DioException &&
        error.type == DioExceptionType.connectionError) {
      return 'No se pudo conectar con el servidor.';
    }
    return 'No se pudo cargar el pedido: $error';
  }
}

class _DetalleContent extends StatelessWidget {
  const _DetalleContent({
    required this.detalle,
    required this.cambiando,
    required this.onCambiarEstado,
  });

  final PedidoDetalle detalle;
  final bool cambiando;
  final ValueChanged<String> onCambiarEstado;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 920;
        final routeColumn = Column(
          children: [
            _RouteCard(detalle: detalle),
            const SizedBox(height: 16),
            _WeatherForecastCard(detalle: detalle),
          ],
        );
        final rightColumn = Column(
          children: [
            if (detalle.siguientes.isNotEmpty) ...[
              _StateActionsCard(
                siguientes: detalle.siguientes,
                busy: cambiando,
                onSelected: onCambiarEstado,
              ),
              const SizedBox(height: 16),
            ],
            _VehicleCard(detalle: detalle),
            const SizedBox(height: 16),
            if (detalle.tarifa != null) ...[
              _TariffCard(tarifa: detalle.tarifa!),
              const SizedBox(height: 16),
            ],
            _HistoryCard(events: detalle.historial),
          ],
        );

        return SingleChildScrollView(
          padding: EdgeInsets.all(compact ? 18 : 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextButton.icon(
                onPressed: () => context.go('/envios'),
                icon: const Icon(Icons.arrow_back, size: 16),
                label: const Text('Volver a envíos'),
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
                        'Registrado: ${_formatDate(detalle.creadoEn)}',
                        style: const TextStyle(
                          color: Color(0xFF687494),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  _StatusBadge(label: _statusLabel(detalle.estado)),
                ],
              ),
              const SizedBox(height: 20),
              if (compact)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    routeColumn,
                    const SizedBox(height: 16),
                    rightColumn,
                  ],
                )
              else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 11, child: routeColumn),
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

class _RouteCard extends StatelessWidget {
  const _RouteCard({required this.detalle});

  final PedidoDetalle detalle;

  @override
  Widget build(BuildContext context) {
    final plan = detalle.plan;
    final distance = plan?.kilometros;
    final duration = plan?.minutos;

    return _DetailCard(
      title: 'Ruta',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 36,
            runSpacing: 12,
            children: [
              _RouteValue(
                label: 'Distancia de la ruta',
                value: distance == null ? '—' : '${_formatMetric(distance)} km',
              ),
              _RouteValue(
                label: 'Tiempo estimado',
                value: duration == null
                    ? '—'
                    : '${_formatMetric(duration)} min',
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 300,
              width: double.infinity,
              child: plan != null && plan.tieneRuta
                  ? LeafletMap(
                      origin: plan.origen!,
                      destination: plan.destino!,
                      route: plan.trazo,
                    )
                  : const _MapUnavailable(),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Ruta calculada con: ${_routeMotorLabel(detalle.motorRuta)}',
            style: const TextStyle(color: Color(0xFF687494), fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _WeatherForecastCard extends StatelessWidget {
  const _WeatherForecastCard({required this.detalle});

  final PedidoDetalle detalle;

  @override
  Widget build(BuildContext context) {
    final forecast = detalle.climaInfo;
    return _DetailCard(
      title: 'Pronóstico del clima',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth < 430 ? 2 : 4;
          final spacing = 12.0;
          final itemWidth =
              (constraints.maxWidth - spacing * (columns - 1)) / columns;
          return Wrap(
            spacing: spacing,
            runSpacing: 14,
            children: [
              SizedBox(
                width: itemWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _ForecastLabel('Clima'),
                    const SizedBox(height: 6),
                    _WeatherBadge(clima: detalle.clima),
                  ],
                ),
              ),
              SizedBox(
                width: itemWidth,
                child: _ForecastValue(
                  label: 'Viento (km/h)',
                  value: _formatMetric(forecast?.vientoKmh),
                ),
              ),
              SizedBox(
                width: itemWidth,
                child: _ForecastValue(
                  label: 'Ráfagas (km/h)',
                  value: _formatMetric(forecast?.rafagasKmh),
                ),
              ),
              SizedBox(
                width: itemWidth,
                child: _ForecastValue(
                  label: 'Fuente del clima',
                  value: forecast?.fuente.isNotEmpty == true
                      ? forecast!.fuente
                      : '—',
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ForecastLabel extends StatelessWidget {
  const _ForecastLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(color: Color(0xFF687494), fontSize: 11),
    );
  }
}

class _ForecastValue extends StatelessWidget {
  const _ForecastValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ForecastLabel(label),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(
            color: Color(0xFF20284A),
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _WeatherBadge extends StatelessWidget {
  const _WeatherBadge({required this.clima});

  final String clima;

  @override
  Widget build(BuildContext context) {
    final normalized = clima.trim().toLowerCase().replaceAll(' ', '_');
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

class _RouteValue extends StatelessWidget {
  const _RouteValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Color(0xFF687494), fontSize: 11),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: const TextStyle(
            color: Color(0xFF20284A),
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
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

class _VehicleCard extends StatelessWidget {
  const _VehicleCard({required this.detalle});

  final PedidoDetalle detalle;

  @override
  Widget build(BuildContext context) {
    final vehicle = detalle.vehiculo?.trim();
    final hasVehicle = vehicle != null && vehicle.isNotEmpty;
    final highlightColor = detalle.planB
        ? const Color(0xFFC63827)
        : const Color(0xFF5065FF);
    return _DetailCard(
      title: 'Vehículo asignado',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hasVehicle)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: detalle.planB
                    ? const Color(0xFFFFF1EF)
                    : const Color(0xFFE9EDFF),
                border: Border.all(color: highlightColor, width: 1.5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    _vehicleIcon(detalle.medio),
                    color: const Color(0xFF20284A),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${_vehicleType(detalle.medio)} $vehicle',
                          style: const TextStyle(
                            color: Color(0xFF20284A),
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          detalle.motivo,
                          style: const TextStyle(
                            color: Color(0xFF687494),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _VehicleRecommendationBadge(planB: detalle.planB),
                ],
              ),
            )
          else
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Text(
                'Vehículo no asignado',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF687494),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _VehicleRecommendationBadge extends StatelessWidget {
  const _VehicleRecommendationBadge({required this.planB});

  final bool planB;

  @override
  Widget build(BuildContext context) {
    final color = planB ? const Color(0xFFC63827) : const Color(0xFF2857B2);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: planB ? const Color(0xFFFFE3DF) : const Color(0xFFD7E9FF),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            planB ? Icons.warning_amber_rounded : Icons.smart_toy_outlined,
            size: 14,
            color: color,
          ),
          const SizedBox(width: 5),
          Text(
            planB ? 'Plan B' : 'Recomendado',
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _TariffCard extends StatelessWidget {
  const _TariffCard({required this.tarifa});

  final TarifaPedido tarifa;

  @override
  Widget build(BuildContext context) {
    final currency = tarifa.moneda.isEmpty ? 'MXN' : tarifa.moneda;
    return _DetailCard(
      title: 'Tarifa',
      child: Column(
        children: [
          for (final concept in tarifa.conceptos)
            _MoneyRow(
              label: concept.concepto,
              amount: concept.monto,
              currency: currency,
            ),
          if (tarifa.conceptos.isNotEmpty) const Divider(height: 16),
          if (tarifa.servicio != null)
            _MoneyRow(
              label: 'Servicio',
              amount: tarifa.servicio,
              currency: currency,
              bold: true,
            ),
          if (tarifa.multiplicador != null)
            _MoneyRow(
              label: 'Multiplicador',
              amount: tarifa.multiplicador,
              suffix: '×',
              currency: '',
            ),
          if (tarifa.seguro != null)
            _MoneyRow(
              label: 'Seguro',
              amount: tarifa.seguro,
              currency: currency,
            ),
          const Divider(height: 16),
          _MoneyRow(
            label: 'Total',
            amount: tarifa.total,
            currency: currency,
            bold: true,
          ),
        ],
      ),
    );
  }
}

class _MoneyRow extends StatelessWidget {
  const _MoneyRow({
    required this.label,
    required this.amount,
    required this.currency,
    this.bold = false,
    this.suffix,
  });

  final String label;
  final num? amount;
  final String currency;
  final bool bold;
  final String? suffix;

  @override
  Widget build(BuildContext context) {
    final value = amount == null
        ? '—'
        : '${amount!.toStringAsFixed(2)}${suffix ?? (currency.isEmpty ? '' : ' $currency')}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: const Color(0xFF455171),
                fontSize: 12,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: const Color(0xFF20284A),
              fontSize: 12,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.events});

  final List<PedidoEvento> events;

  @override
  Widget build(BuildContext context) {
    return _DetailCard(
      title: 'Historial',
      child: events.isEmpty
          ? const Text(
              'Sin eventos registrados',
              style: TextStyle(color: Color(0xFF687494), fontSize: 12),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var index = 0; index < events.length; index++)
                  Padding(
                    padding: EdgeInsets.only(
                      bottom: index == events.length - 1 ? 0 : 14,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 5),
                          child: Icon(
                            Icons.circle,
                            size: 9,
                            color: _historyColor(events[index].estado),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _historyLabel(events[index].estado),
                                style: const TextStyle(
                                  color: Color(0xFF20284A),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _formatDate(events[index].fecha),
                                style: const TextStyle(
                                  color: Color(0xFF687494),
                                  fontSize: 11,
                                ),
                              ),
                              if (events[index].por != null)
                                Text(
                                  'por ${events[index].por}',
                                  style: const TextStyle(
                                    color: Color(0xFF687494),
                                    fontSize: 11,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}

/// Botones para pasar el pedido a los estados que permite el backend ("siguientes").
class _StateActionsCard extends StatelessWidget {
  const _StateActionsCard({
    required this.siguientes,
    required this.busy,
    required this.onSelected,
  });

  final List<String> siguientes;
  final bool busy;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return _DetailCard(
      title: 'Cambiar estado',
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final estado in siguientes)
            estado == 'cancelado'
                ? OutlinedButton.icon(
                    onPressed: busy ? null : () => onSelected(estado),
                    icon: Icon(_accionIcon(estado), size: 18),
                    label: Text(_accionLabel(estado)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _accionColor(estado),
                      side: BorderSide(color: _accionColor(estado)),
                    ),
                  )
                : FilledButton.icon(
                    onPressed: busy ? null : () => onSelected(estado),
                    icon: Icon(_accionIcon(estado), size: 18),
                    label: Text(_accionLabel(estado)),
                    style: FilledButton.styleFrom(
                      backgroundColor: _accionColor(estado),
                    ),
                  ),
        ],
      ),
    );
  }
}

String _accionLabel(String estado) => switch (estado) {
  'en_camino' => 'Despachar',
  'entregado' => 'Marcar entregado',
  'cancelado' => 'Cancelar pedido',
  _ => estado,
};

IconData _accionIcon(String estado) => switch (estado) {
  'en_camino' => Icons.local_shipping_outlined,
  'entregado' => Icons.check_circle_outline,
  'cancelado' => Icons.close,
  _ => Icons.arrow_forward,
};

Color _accionColor(String estado) => switch (estado) {
  'entregado' => const Color(0xFF15945F),
  'cancelado' => const Color(0xFFC63827),
  _ => const Color(0xFF2857B2),
};

class _DetailCard extends StatelessWidget {
  const _DetailCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE1E6F2)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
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

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (label) {
      'En camino' => (const Color(0xFFDDF5EB), const Color(0xFF087A50)),
      'Entregado' => (const Color(0xFFDDF5EB), const Color(0xFF087A50)),
      'Cancelado' => (const Color(0xFFFFE3DF), const Color(0xFFC63827)),
      _ => (const Color(0xFFFFEBD6), const Color(0xFF9B5100)),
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

class _DetalleError extends StatelessWidget {
  const _DetalleError({required this.message, required this.onRetry});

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
                  onPressed: () => context.go('/envios'),
                  child: const Text('Volver a envíos'),
                ),
                FilledButton.tonal(
                  onPressed: onRetry,
                  child: const Text('Reintentar'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

String _formatDate(String value) {
  if (value.isEmpty) return '—';
  return value.replaceFirst('T', ' ');
}

String _routeMotorLabel(String? motor) {
  switch (motor?.trim().toLowerCase()) {
    case 'ors':
    case 'openrouteservice':
      return 'ORS';
    case 'dijkstra':
      return 'Dijkstra';
    case null:
    case '':
      return 'No disponible';
    default:
      return motor!;
  }
}

String _formatMetric(num? value) {
  if (value == null) return '—';
  return value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toString();
}

String _statusLabel(String status) {
  switch (status.trim().toLowerCase()) {
    case 'en_camino':
      return 'En camino';
    case 'entregado':
      return 'Entregado';
    case 'cancelado':
      return 'Cancelado';
    case 'registrado':
      return 'Registrado';
    default:
      return status.isEmpty ? 'Registrado' : status;
  }
}

String _historyLabel(String status) {
  switch (status.trim().toLowerCase()) {
    case 'registrado':
      return 'Envío registrado';
    case 'en_camino':
      return 'En camino';
    case 'entregado':
      return 'Entregado';
    case 'cancelado':
      return 'Pedido cancelado';
    default:
      return status;
  }
}

Color _historyColor(String status) {
  switch (status.trim().toLowerCase()) {
    case 'en_camino':
      return const Color(0xFF2857B2);
    case 'entregado':
      return const Color(0xFF12A66A);
    case 'cancelado':
      return const Color(0xFFE24B3B);
    default:
      return const Color(0xFFF29A27);
  }
}

String _vehicleType(String type) {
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
      return type.isEmpty ? 'Vehículo' : type;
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
      return Icons.local_shipping_outlined;
  }
}
