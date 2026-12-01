import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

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
          return _DetalleContent(detalle: snapshot.data!);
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
  const _DetalleContent({required this.detalle});

  final PedidoDetalle detalle;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 920;
        final routeCard = _RouteCard(detalle: detalle);
        final rightColumn = Column(
          children: [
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
                    routeCard,
                    const SizedBox(height: 16),
                    rightColumn,
                  ],
                )
              else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 11, child: routeCard),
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
    final salida = _eventTime(detalle.historial, 'en_camino');
    final entrega = _eventTime(detalle.historial, 'entregado');

    return _DetailCard(
      title: 'Ruta',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 36,
            runSpacing: 12,
            children: [
              _TimeValue(label: 'Hora de salida', value: salida),
              _TimeValue(label: 'Entregado a las', value: entrega),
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
          if (plan?.indicacion != null && plan!.indicacion!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              plan.indicacion!,
              style: const TextStyle(color: Color(0xFF687494), fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}

class _TimeValue extends StatelessWidget {
  const _TimeValue({required this.label, required this.value});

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
    return _DetailCard(
      title: 'Vehículo asignado',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hasVehicle)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFE9EDFF),
                border: Border.all(color: const Color(0xFF5065FF), width: 1.5),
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
                  const _RecommendedBadge(),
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

String _eventTime(List<PedidoEvento> events, String status) {
  for (final event in events) {
    if (event.estado.trim().toLowerCase() == status) {
      return _formatDate(event.fecha);
    }
  }
  return '—';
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
