import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/sesion.dart';
import '../../core/tema.dart';
import '../../widgets/comunes/chip_fuente.dart';
import '../../data/pedidos/models/pedido_detalle.dart';
import '../../data/pedidos/service/pedido_service.dart';
import '../../data/repartidor/models/repartidor_ruta.dart';
import '../../data/repartidor/service/repartidor_service.dart';
import '../../widgets/admin_layout.dart';
import '../../widgets/leaflet_map.dart';
import '../../widgets/repartidor_top_bar.dart';

class RutaRepartidorScreen extends StatefulWidget {
  const RutaRepartidorScreen({
    required this.vehiculoId,
    required this.initialMotor,
    super.key,
  });

  final String vehiculoId;
  final String initialMotor;

  @override
  State<RutaRepartidorScreen> createState() => _RutaRepartidorScreenState();
}

class _RutaRepartidorScreenState extends State<RutaRepartidorScreen> {
  final RepartidorService _routeService = RepartidorService();
  final PedidoService _orderService = PedidoService();
  late String _motor;
  RepartidorRuta? _ruta;
  String? _error;
  bool _loading = true;
  bool _updatingState = false;

  @override
  void initState() {
    super.initState();
    _motor = _validMotor(widget.initialMotor);
    _loadRoute();
  }

  @override
  void didUpdateWidget(covariant RutaRepartidorScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.vehiculoId != widget.vehiculoId) {
      _ruta = null;
      _motor = _validMotor(widget.initialMotor);
      _loadRoute();
    }
  }

  String _validMotor(String value) =>
      value == 'ors' || value == 'dijkstra' ? value : 'dijkstra';

  Future<void> _loadRoute() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final route = await _routeService.obtenerRuta(
        widget.vehiculoId,
        motor: _motor,
      );
      if (mounted) setState(() => _ruta = route);
    } catch (error) {
      if (!mounted) return;
      _redirectIfUnauthorized(error);
      setState(() => _error = _errorMessage(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _selectMotor(String motor) async {
    if (motor == _motor || _loading || _updatingState) return;
    setState(() => _motor = motor);
    await _loadRoute();
  }

  Future<void> _changeOrderState(String newState) async {
    final current = _ruta?.pedidoActual;
    if (current == null || _updatingState) return;

    if (newState == 'cancelado') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Cancelar pedido'),
          content: Text('¿Confirmas cancelar el pedido ${current.folio}?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Volver'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFC63827),
              ),
              child: const Text('Cancelar pedido'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    setState(() {
      _updatingState = true;
      _error = null;
    });
    try {
      await _orderService.actualizarEstado(current.folio, newState);
      await _loadRoute();
    } catch (error) {
      if (!mounted) return;
      _redirectIfUnauthorized(error);
      setState(() => _error = _errorMessage(error));
    } finally {
      if (mounted) setState(() => _updatingState = false);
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

  @override
  Widget build(BuildContext context) {
    final route = _ruta;
    final activeStop = route?.pedidoActual;
    return Scaffold(
      backgroundColor: AdminLayout.canvas,
      body: Column(
        children: [
          const RepartidorTopBar(),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 850;
                return SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 16 : 32,
                    vertical: 24,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1180),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _RoutePageHeading(
                            vehicleId: widget.vehiculoId,
                            route: route,
                            activeStop: activeStop,
                            loading: _loading,
                            // Elegir otro vehículo es cosa del admin; el repartidor solo
                            // tiene el suyo.
                            onBack: Sesion.usuario?.esAdmin == true
                                ? () => context.go('/repartidor/pedidos')
                                : null,
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 14),
                            _RouteErrorBanner(
                              message: _error!,
                              onRetry: _loadRoute,
                            ),
                          ],
                          if (_loading && route == null)
                            const SizedBox(
                              height: 360,
                              child: Center(child: CircularProgressIndicator()),
                            )
                          else if (route != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 18),
                              child: _RouteContent(
                                route: route,
                                compact: compact,
                                loading: _loading,
                                updatingState: _updatingState,
                                onChangeState: _changeOrderState,
                                onRefresh: _loadRoute,
                                motorSelector: _RouteEngineSelector(
                                  selectedMotor: _motor,
                                  onChanged: _selectMotor,
                                  enabled: !_loading && !_updatingState,
                                ),
                              ),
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

class _RoutePageHeading extends StatelessWidget {
  const _RoutePageHeading({
    required this.vehicleId,
    required this.route,
    required this.activeStop,
    required this.loading,
    required this.onBack,
  });

  final String vehicleId;
  final RepartidorRuta? route;
  final ParadaRuta? activeStop;
  final bool loading;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final (label, color, background) = switch (activeStop?.estado) {
      'registrado' => (
        'En espera',
        const Color(0xFF9B5100),
        const Color(0xFFFFEBD6),
      ),
      'en_camino' => (
        'En ruta',
        const Color(0xFF2857B2),
        const Color(0xFFE9EDFF),
      ),
      'entregado' => (
        'Entregado',
        const Color(0xFF087A50),
        const Color(0xFFDDF5EB),
      ),
      'cancelado' => (
        'Cancelado',
        const Color(0xFFC63827),
        const Color(0xFFFFE3DF),
      ),
      _ => (
        route == null
            ? loading
                  ? 'Cargando ruta'
                  : 'Ruta no disponible'
            : 'Sin pedidos',
        const Color(0xFF58627A),
        const Color(0xFFE9ECF2),
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (onBack != null) ...[
          TextButton.icon(
            onPressed: onBack,
            style: TextButton.styleFrom(
              alignment: Alignment.centerLeft,
              foregroundColor: const Color(0xFF526080),
              padding: EdgeInsets.zero,
            ),
            icon: const Icon(Icons.arrow_back, size: 18),
            label: const Text('Elegir otro vehículo'),
          ),
          const SizedBox(height: 7),
        ],
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 10,
          children: [
            Text(
              'Ruta de $vehicleId',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: const Color(0xFF171D3C),
                fontWeight: FontWeight.w800,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.circle, size: 8, color: color),
                  const SizedBox(width: 7),
                  Text(
                    label,
                    style: TextStyle(
                      color: color,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _RouteEngineSelector extends StatelessWidget {
  const _RouteEngineSelector({
    required this.selectedMotor,
    required this.onChanged,
    required this.enabled,
  });

  final String selectedMotor;
  final ValueChanged<String> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    // Va dentro de la tarjeta "Cómo se calculó esta ruta": sin tarjeta propia.
    return Padding(
      padding: EdgeInsets.zero,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          Wrap(
            spacing: 8,
            children: [
              _EngineOption(
                label: 'Dijkstra',
                selected: selectedMotor == 'dijkstra',
                enabled: enabled,
                onTap: () => onChanged('dijkstra'),
              ),
              _EngineOption(
                label: 'ORS',
                selected: selectedMotor == 'ors',
                enabled: enabled,
                onTap: () => onChanged('ors'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EngineOption extends StatelessWidget {
  const _EngineOption({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFE9EDFF) : Colors.white,
          border: Border.all(
            color: selected ? AdminLayout.blue : const Color(0xFFDDE2EC),
          ),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              size: 17,
              color: selected ? AdminLayout.blue : const Color(0xFF8790A8),
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                color: selected ? AdminLayout.blue : const Color(0xFF526080),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RouteContent extends StatelessWidget {
  const _RouteContent({
    required this.route,
    required this.compact,
    required this.loading,
    required this.updatingState,
    required this.onChangeState,
    required this.motorSelector,
    required this.onRefresh,
  });

  final RepartidorRuta route;
  final bool compact;
  final bool loading;
  final bool updatingState;
  final ValueChanged<String> onChangeState;
  final Widget motorSelector;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final current = route.pedidoActual;
    final summary = _DailySummary.fromRoute(route, current);
    final mapOrigin = route.posicion?.coordenada;
    final mapDestination = current?.coordenada;

    final isBusy = loading || updatingState;
    final currentCard = _CurrentOrderCard(
      route: route,
      current: current,
      busy: isBusy,
      onChangeState: onChangeState,
    );
    final mapCard = _RouteMapCard(
      origin: mapOrigin,
      destination: mapDestination,
      trace: route.tramo?.trazo ?? const [],
    );
    final stopsCard = _StopsCard(stops: route.paradas);
    final summaryCard = _SummaryCard(summary: summary);
    final occupancyCard = _OccupancyCard(occupancy: route.ocupacion);

    final actionBar = current?.estado == 'en_camino'
        ? _RouteActionBar(
            current: current,
            busy: isBusy,
            onChangeState: onChangeState,
            // El backend solo deja cancelar al admin (el repartidor marca en camino/entregado).
            canCancel: Sesion.usuario?.esAdmin == true,
          )
        : null;
    final pedidoYAccion = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        currentCard,
        if (actionBar != null) ...[const SizedBox(height: 12), actionBar],
      ],
    );
    final comoSeCalculo = _ComoSeCalculoRuta(route: route, motorSelector: motorSelector);

    // Sin pedidos pendientes: no hay a dónde ir, así que nada de mapa; un cierre de ruta.
    if (current == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _RutaCompletada(onRefresh: onRefresh),
          const SizedBox(height: 14),
          summaryCard,
        ],
      );
    }

    // Orden: cómo se calculó (franja compacta) → la parada actual con su botón → el mapa →
    // las paradas y el resumen. Lo que el repartidor toca va arriba, sin tener que bajar.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        comoSeCalculo,
        const SizedBox(height: 14),
        if (compact) ...[
          pedidoYAccion,
          const SizedBox(height: 14),
          mapCard,
          const SizedBox(height: 14),
          stopsCard,
          const SizedBox(height: 14),
          summaryCard,
          const SizedBox(height: 14),
          occupancyCard,
        ] else ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 6,
                child: Column(
                  children: [
                    pedidoYAccion,
                    const SizedBox(height: 14),
                    mapCard,
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 4,
                child: Column(
                  children: [
                    stopsCard,
                    const SizedBox(height: 14),
                    summaryCard,
                    const SizedBox(height: 14),
                    occupancyCard,
                  ],
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Cuando ya no quedan paradas: felicitar y decir qué sigue, en lugar de un mapa vacío.
class _RutaCompletada extends StatelessWidget {
  const _RutaCompletada({required this.onRefresh});

  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      decoration: BoxDecoration(
        color: Tema.bienFondo,
        borderRadius: BorderRadius.circular(Tema.radio),
        border: Border.all(color: Tema.bien.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          const CircleAvatar(
            radius: 34,
            backgroundColor: Tema.bien,
            child: Icon(Icons.emoji_events_outlined, color: Colors.white, size: 34),
          ),
          const SizedBox(height: 16),
          const Text(
            '¡Felicidades, completaste tu ruta!',
            textAlign: TextAlign.center,
            style: TextStyle(color: Tema.texto, fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          const Text(
            'Entregaste todos los pedidos de tu vehículo. Regresa al almacén y pide que te '
            'asignen pedidos nuevos.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Tema.textoMedio, fontSize: 14),
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh),
            label: const Text('Buscar pedidos nuevos'),
          ),
        ],
      ),
    );
  }
}

/// "Cómo se calculó" en una franja: con qué motor salió el tramo actual (de verdad, no el
/// que se pidió), una nota del orden de paradas y el selector para probar el otro motor.
class _ComoSeCalculoRuta extends StatelessWidget {
  const _ComoSeCalculoRuta({required this.route, required this.motorSelector});

  final RepartidorRuta route;
  final Widget motorSelector;

  @override
  Widget build(BuildContext context) {
    final tramo = route.tramo;
    final pedido = route.motor == 'ors' ? 'openrouteservice' : route.motor;
    final fuente = tramo?.fuente ?? '';
    final cambio = fuente.isNotEmpty && fuente != pedido && fuente != 'linea_recta';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: Tema.cajaTarjeta(colorBorde: cambio ? Tema.aviso.withValues(alpha: 0.4) : null),
      child: Wrap(
        spacing: 14,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.account_tree_outlined, size: 18, color: Tema.azul),
              SizedBox(width: 6),
              Text('Cómo se calculó', style: TextStyle(color: Tema.texto, fontWeight: FontWeight.w700)),
            ],
          ),
          if (fuente.isNotEmpty) ChipFuente(fuente, prefijo: 'tramo con'),
          Tooltip(
            message: 'Flota mete cada pedido nuevo donde agrega menos kilómetros y luego mejora '
                'el recorrido con 2-opt.',
            child: Text('${route.paradas.length} paradas ordenadas con 2-opt', style: Tema.etiqueta),
          ),
          if (cambio)
            Text(
              'Se pidió ${Fuente.de(route.motor).etiqueta}, salió ${Fuente.de(fuente).etiqueta}',
              style: const TextStyle(color: Tema.aviso, fontSize: 12, fontWeight: FontWeight.w600),
            ),
          motorSelector,
        ],
      ),
    );
  }
}

class _CurrentOrderCard extends StatelessWidget {
  const _CurrentOrderCard({
    required this.route,
    required this.current,
    required this.busy,
    required this.onChangeState,
  });

  final RepartidorRuta route;
  final ParadaRuta? current;
  final bool busy;
  final ValueChanged<String> onChangeState;

  @override
  Widget build(BuildContext context) {
    final stop = current;
    if (stop == null) {
      return const _RouteCard(
        child: _EmptyRouteMessage(
          title: 'No hay pedidos pendientes',
          message: 'El vehículo no tiene más paradas asignadas.',
        ),
      );
    }

    final leg = route.tramo;
    return _RouteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _SectionLabel('PEDIDO ACTUAL'),
          const SizedBox(height: 9),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              Text(
                stop.folio,
                style: const TextStyle(
                  color: Color(0xFF1E2A52),
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              _PriorityBadge(priority: stop.prioridad),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _InfoPill(
                icon: Icons.location_on_outlined,
                text: _zoneLabel(stop.zona),
              ),
              if (stop.fragil)
                const _InfoPill(
                  icon: Icons.warning_amber_rounded,
                  text: 'Frágil',
                ),
              if (stop.refrigerado)
                const _InfoPill(icon: Icons.ac_unit, text: 'Refrigerado'),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 26,
            runSpacing: 12,
            children: [
              _Metric(
                label: 'Distancia a recorrer',
                value: leg?.km == null ? '—' : '${_formatNumber(leg!.km!)} km',
                icon: Icons.route_outlined,
              ),
              _Metric(
                label: 'Tiempo estimado',
                value: leg?.minutos == null
                    ? '—'
                    : '${_formatNumber(leg!.minutos!)} min',
                icon: Icons.schedule,
              ),
            ],
          ),
          if (route.nota != null && route.nota!.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              route.nota!,
              style: const TextStyle(color: Color(0xFF687494), fontSize: 12),
            ),
          ],
          // «Salir a ruta» es del repartidor: el backend no deja al admin marcar «en camino».
          if (stop.estado == 'registrado' && Sesion.usuario?.esAdmin != true) ...[
            const SizedBox(height: 18),
            SizedBox(
              height: 50,
              child: FilledButton.icon(
                onPressed: busy ? null : () => onChangeState('en_camino'),
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text(busy ? 'Actualizando ruta...' : 'Salir a ruta'),
                style: FilledButton.styleFrom(
                  backgroundColor: AdminLayout.blue,
                  foregroundColor: Colors.white,
                  textStyle: const TextStyle(fontWeight: FontWeight.w700),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RouteMapCard extends StatelessWidget {
  const _RouteMapCard({
    required this.origin,
    required this.destination,
    required this.trace,
  });

  final CoordenadaPedido? origin;
  final CoordenadaPedido? destination;
  final List<CoordenadaPedido> trace;

  @override
  Widget build(BuildContext context) {
    return _RouteCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(18, 17, 18, 12),
            child: Text(
              'Mapa de ruta',
              style: TextStyle(
                color: Color(0xFF20284A),
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          SizedBox(
            height: 320,
            child: origin != null && destination != null
                ? ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(16),
                    ),
                    child: LeafletMap(
                      origin: origin!,
                      destination: destination!,
                      route: trace,
                      originLabel: 'Posición actual',
                      originColor: '#2857B2',
                    ),
                  )
                : const _MapUnavailable(),
          ),
        ],
      ),
    );
  }
}

class _StopsCard extends StatelessWidget {
  const _StopsCard({required this.stops});

  final List<ParadaRuta> stops;

  @override
  Widget build(BuildContext context) {
    final sorted = [...stops]..sort((a, b) => a.orden.compareTo(b.orden));
    return _RouteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Pedidos / paradas',
                  style: TextStyle(
                    color: Color(0xFF20284A),
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '${stops.length} ${stops.length == 1 ? 'pedido' : 'pedidos'}',
                style: const TextStyle(color: Color(0xFF687494), fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (sorted.isEmpty)
            const _EmptyRouteMessage(
              title: 'Ruta completada',
              message: 'No quedan pedidos en la lista de paradas.',
            )
          else
            for (var index = 0; index < sorted.length; index++) ...[
              _StopRow(stop: sorted[index]),
              if (index < sorted.length - 1) const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }
}

class _StopRow extends StatelessWidget {
  const _StopRow({required this.stop});

  final ParadaRuta stop;

  @override
  Widget build(BuildContext context) {
    final isCurrent = stop.orden == 1;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isCurrent ? const Color(0xFFF0F3FF) : const Color(0xFFF8F9FC),
        border: Border.all(
          color: isCurrent ? const Color(0xFF9DACE4) : const Color(0xFFE8EBF2),
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isCurrent ? AdminLayout.blue : const Color(0xFFE7EAF2),
              shape: BoxShape.circle,
            ),
            child: Text(
              '${stop.orden}',
              style: TextStyle(
                color: isCurrent ? Colors.white : const Color(0xFF526080),
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      stop.folio,
                      style: const TextStyle(
                        color: Color(0xFF20284A),
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    _PriorityBadge(priority: stop.prioridad, compact: true),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  '${_formatDistance(stop.kmAcumulado)}  ·  ${_formatMinutes(stop.minAcumulado)}',
                  style: const TextStyle(
                    color: Color(0xFF687494),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          if (isCurrent)
            const Icon(Icons.navigation, color: AdminLayout.blue, size: 18),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.summary});

  final _DailySummary summary;

  @override
  Widget build(BuildContext context) {
    return _RouteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Resumen del día',
            style: TextStyle(
              color: Color(0xFF20284A),
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _SummaryMetric(
                  label: 'Restantes',
                  value: '${summary.remaining}',
                  unit: 'pedidos',
                  icon: Icons.inventory_2_outlined,
                  color: AdminLayout.blue,
                ),
              ),
              Expanded(
                child: _SummaryMetric(
                  label: 'Tiempo en ruta',
                  value: summary.time == null
                      ? '—'
                      : _formatNumber(summary.time!),
                  unit: 'min',
                  icon: Icons.schedule,
                  color: const Color(0xFF9255B4),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SummaryMetric(
            label: 'Distancia recorrida',
            value: summary.distance == null
                ? '—'
                : _formatNumber(summary.distance!),
            unit: 'km',
            icon: Icons.route_outlined,
            color: const Color(0xFF087A50),
          ),
        ],
      ),
    );
  }
}

class _DailySummary {
  const _DailySummary({
    required this.remaining,
    required this.time,
    required this.distance,
  });

  final int remaining;
  final num? time;
  final num? distance;

  factory _DailySummary.fromRoute(RepartidorRuta route, ParadaRuta? current) =>
      _DailySummary(
        remaining: route.paradas.length,
        time: current?.minAcumulado,
        distance: current?.kmAcumulado,
      );
}

class _OccupancyCard extends StatelessWidget {
  const _OccupancyCard({required this.occupancy});

  final OcupacionRuta occupancy;

  @override
  Widget build(BuildContext context) {
    return _RouteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Ocupación del vehículo',
            style: TextStyle(
              color: Color(0xFF20284A),
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 13),
          _CapacityLine(
            label: 'Pedidos',
            current: occupancy.pedidos,
            maximum: occupancy.maxPedidos,
            icon: Icons.inventory_2_outlined,
          ),
          const SizedBox(height: 9),
          _CapacityLine(
            label: 'Peso',
            current: occupancy.kg,
            maximum: occupancy.maxKg,
            unit: 'kg',
            icon: Icons.scale_outlined,
          ),
          const SizedBox(height: 9),
          _CapacityLine(
            label: 'Volumen',
            current: occupancy.litros,
            maximum: occupancy.maxLitros,
            unit: 'L',
            icon: Icons.view_in_ar_outlined,
          ),
        ],
      ),
    );
  }
}

class _CapacityLine extends StatelessWidget {
  const _CapacityLine({
    required this.label,
    required this.current,
    required this.maximum,
    required this.icon,
    this.unit,
  });

  final String label;
  final num current;
  final num maximum;
  final IconData icon;
  final String? unit;

  @override
  Widget build(BuildContext context) {
    final suffix = unit == null ? '' : ' $unit';
    return Row(
      children: [
        Icon(icon, size: 17, color: const Color(0xFF687494)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: Color(0xFF687494), fontSize: 12),
          ),
        ),
        Text(
          '${_formatNumber(current)}$suffix / ${_formatNumber(maximum)}$suffix',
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

class _RouteActionBar extends StatelessWidget {
  const _RouteActionBar({
    required this.current,
    required this.busy,
    required this.onChangeState,
    required this.canCancel,
  });

  final ParadaRuta? current;
  final bool busy;
  final ValueChanged<String> onChangeState;
  final bool canCancel;

  @override
  Widget build(BuildContext context) {
    if (current == null) return const SizedBox.shrink();
    final state = current!.estado;
    if (state == 'en_camino') {
      return Row(
        children: [
          if (canCancel) ...[
            Expanded(
              child: SizedBox(
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: busy ? null : () => onChangeState('cancelado'),
                  icon: const Icon(Icons.close),
                  label: const Text('Cancelar'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFC63827),
                    side: const BorderSide(color: Color(0xFFC63827)),
                    textStyle: const TextStyle(fontWeight: FontWeight.w700),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            flex: 2,
            child: SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: busy ? null : () => onChangeState('entregado'),
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('Entregar pedido'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF15945F),
                  foregroundColor: Colors.white,
                  textStyle: const TextStyle(fontWeight: FontWeight.w700),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }
    return const SizedBox.shrink();
  }
}

class _RouteErrorBanner extends StatelessWidget {
  const _RouteErrorBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFE9E6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFFC7C0)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Color(0xFFC63827), size: 19),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: Color(0xFF9C2B1F), fontSize: 12),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Reintentar')),
        ],
      ),
    );
  }
}

class _PriorityBadge extends StatelessWidget {
  const _PriorityBadge({required this.priority, this.compact = false});

  final String priority;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final (label, foreground, background) = _priorityStyle(priority);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 10,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontSize: compact ? 10 : 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

(String, Color, Color) _priorityStyle(String priority) {
  switch (priority.trim().toLowerCase()) {
    case 'mismo_dia':
    case 'mismo día':
      return ('Mismo día', const Color(0xFFC63827), const Color(0xFFFFE3DF));
    case 'express':
      return ('Express', const Color(0xFF946200), const Color(0xFFFFF1C2));
    case 'normal':
      return ('Normal', const Color(0xFF2857B2), const Color(0xFFE9EDFF));
    case 'urgente':
      return ('Urgente', const Color(0xFFC63827), const Color(0xFFFFE3DF));
    default:
      return (
        _priorityLabel(priority),
        const Color(0xFF58627A),
        const Color(0xFFE9ECF2),
      );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F3F8),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: const Color(0xFF687494)),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(
              color: Color(0xFF526080),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value, required this.icon});

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: AdminLayout.blue, size: 18),
        const SizedBox(width: 7),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(color: Color(0xFF687494), fontSize: 10),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(
                color: Color(0xFF20284A),
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.label,
    required this.value,
    required this.unit,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final String unit;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 19),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(color: Color(0xFF687494), fontSize: 11),
        ),
        const SizedBox(height: 4),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: value,
                style: const TextStyle(
                  color: Color(0xFF20284A),
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
              TextSpan(
                text: ' $unit',
                style: const TextStyle(color: Color(0xFF687494), fontSize: 11),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      color: Color(0xFF687494),
      fontSize: 10,
      letterSpacing: 0.9,
      fontWeight: FontWeight.w700,
    ),
  );
}

class _EmptyRouteMessage extends StatelessWidget {
  const _EmptyRouteMessage({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFF20284A),
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            message,
            style: const TextStyle(color: Color(0xFF687494), fontSize: 12),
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
      color: Color(0xFFE9EDF5),
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Text(
            'No hay coordenadas suficientes para mostrar el mapa de esta parada.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF687494), fontSize: 12),
          ),
        ),
      ),
    );
  }
}

class _RouteCard extends StatelessWidget {
  const _RouteCard({
    required this.child,
    this.padding = const EdgeInsets.all(18),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE1E6F2)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080C1D4A),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }
}

String _priorityLabel(String priority) {
  switch (priority.trim().toLowerCase()) {
    case 'mismo_dia':
    case 'mismo día':
      return 'Mismo día';
    case 'urgente':
      return 'Urgente';
    case 'normal':
      return 'Normal';
    default:
      return priority.isEmpty ? 'Sin prioridad' : priority;
  }
}

String _zoneLabel(String zone) {
  if (zone.isEmpty) return 'Sin zona';
  return zone
      .split('_')
      .map(
        (part) => part.isEmpty
            ? part
            : '${part[0].toUpperCase()}${part.substring(1)}',
      )
      .join(' ');
}

String _formatDistance(num? value) =>
    value == null ? '— km' : '${_formatNumber(value)} km';

String _formatMinutes(num? value) =>
    value == null ? '— min' : '${_formatNumber(value)} min';

String _formatNumber(num value) {
  if (value is int || value == value.roundToDouble()) {
    return value.toInt().toString();
  }
  return value
      .toStringAsFixed(2)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
}
