import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/pedidos/models/dashboard_metrics.dart';
import '../../data/pedidos/service/dashboard_metrics_service.dart';
import '../../widgets/admin_layout.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final DashboardMetricsService _service = DashboardMetricsService();
  DashboardMetrics? _metrics;
  bool _loading = true;
  String? _error;
  int _selectedDays = 14;
  DateTime? _updatedAt;

  static const _periods = <(int, String)>[
    (1, 'Hoy'),
    (7, '7 días'),
    (14, '14 días'),
    (30, '30 días'),
    (90, '90 días'),
  ];

  @override
  void initState() {
    super.initState();
    _loadMetrics();
  }

  Future<void> _loadMetrics() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final metrics = await _service.obtener(dias: _selectedDays);
      if (!mounted) return;
      setState(() {
        _metrics = metrics;
        _updatedAt = DateTime.now();
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = _errorMessage(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _errorMessage(Object error) {
    if (error is DioException) {
      if (error.type == DioExceptionType.connectionError) {
        return 'No se pudo conectar con la API. Comprueba que esté activa en '
            'http://localhost:8080.';
      }
      if (error.response?.statusCode != null) {
        return 'La API respondió con el error HTTP '
            '${error.response!.statusCode}.';
      }
    }
    return 'No se pudieron cargar las métricas: $error';
  }

  @override
  Widget build(BuildContext context) {
    return AdminLayout(
      currentRoute: '/dashboard',
      child: _metrics == null && _loading
          ? const Center(child: CircularProgressIndicator())
          : _metrics == null
          ? _InitialError(
              message: _error ?? 'No se pudieron cargar los datos.',
              onRetry: _loadMetrics,
            )
          : _buildDashboard(context, _metrics!),
    );
  }

  Widget _buildDashboard(BuildContext context, DashboardMetrics metrics) {
    final activeOrders =
        (metrics.estado['registrado'] ?? 0) +
        (metrics.estado['en_camino'] ?? 0);

    return Stack(
      children: [
        SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _header(context),
                  const SizedBox(height: 24),
                  _periodSelector(),
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    _ErrorBanner(message: _error!, onRetry: _loadMetrics),
                  ],
                  // ── 1. Negocio: cuánto se vendió y cuántos pedidos ───────────────
                  const SizedBox(height: 24),
                  const _Seccion(
                    titulo: 'Negocio',
                    detalle: 'Pedidos e ingresos del periodo.',
                  ),
                  const SizedBox(height: 12),
                  _ResponsiveGrid(
                    children: [
                      _SummaryCard(
                        title: 'Envíos activos',
                        value: _formatInteger(activeOrders),
                        detail: 'Registrados o en camino',
                        icon: Icons.local_shipping_outlined,
                        color: AdminLayout.blue,
                      ),
                      _SummaryCard(
                        title: 'Entregados',
                        value: _formatInteger(metrics.resumen.entregados),
                        detail:
                            '${_formatInteger(metrics.resumen.total)} pedidos en el periodo',
                        icon: Icons.check_circle_outline,
                        color: const Color(0xFF137A3F),
                      ),
                      _IndicatorCard(
                        title: 'Ingresos estimados',
                        value: _formatCurrency(metrics.resumen.ingresosMxn),
                        note: 'Suma de tarifas, sin cancelados',
                        icon: Icons.payments_outlined,
                      ),
                      _IndicatorCard(
                        title: 'Ticket promedio',
                        value: _formatCurrency(
                          metrics.resumen.ticketPromedioMxn,
                        ),
                        note: 'Tarifa promedio por pedido',
                        icon: Icons.receipt_long_outlined,
                      ),
                      _IndicatorCard(
                        title: 'Tiempo de entrega',
                        value: _formatDuration(
                          metrics.resumen.minutosEntregaPromedio,
                        ),
                        note: 'De registrado a entregado',
                        icon: Icons.schedule_outlined,
                      ),
                      _StatusCard(counts: metrics.estado),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _DailyOrdersCard(
                    days: metrics.porDia,
                    startDate: metrics.desde,
                    period: _selectedDays,
                  ),

                  // ── 2. Decisiones: qué eligió el modelo (y las reglas) ─────────
                  const SizedBox(height: 28),
                  const _Seccion(
                    titulo: 'Decisiones del modelo',
                    detalle:
                        'Qué medio eligió recomendar (modelo de IA + reglas del negocio) y cuándo no se pudo.',
                  ),
                  const SizedBox(height: 12),
                  _ResponsiveGrid(
                    children: [
                      _BreakdownCard(
                        title: 'Medio asignado',
                        subtitle: 'Lo que decidió el modelo (más las reglas) para cada pedido',
                        counts: metrics.medio,
                        group: 'medio',
                      ),
                      _BreakdownCard(
                        title: 'Prioridad',
                        subtitle: 'Normal, mismo día o express',
                        counts: metrics.prioridad,
                        group: 'prioridad',
                        order: const ['normal', 'mismo_dia', 'express'],
                      ),
                      _IndicatorCard(
                        title: 'Plan B',
                        value: _formatPercent(
                          metrics.resumen.planB,
                          metrics.resumen.total,
                        ),
                        note:
                            '${_formatInteger(metrics.resumen.planB)} pedidos sin respuesta del modelo',
                        icon: Icons.alt_route_outlined,
                      ),
                    ],
                  ),

                  // ── 3. Cómo se calculó: motores y fuentes de datos ─────────────
                  const SizedBox(height: 28),
                  _Seccion(
                    titulo: 'Cómo se calculó',
                    detalle:
                        'Con qué motor salieron las rutas y de dónde vino el clima.',
                    accion: TextButton.icon(
                      onPressed: () => context.go('/sistema'),
                      icon: const Icon(Icons.monitor_heart_outlined, size: 18),
                      label: const Text('Ver Sistema'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _ResponsiveGrid(
                    children: [
                      _BreakdownCard(
                        title: 'Con qué se calculó la ruta',
                        subtitle:
                            'Lo que de verdad se usó, no solo lo que se pidió',
                        counts: metrics.ruta,
                        group: 'ruta',
                      ),
                      _BreakdownCard(
                        title: 'Motor de rutas elegido',
                        subtitle: 'Motor seleccionado en el formulario',
                        counts: metrics.motorElegido,
                        group: 'motor',
                      ),
                      _BreakdownCard(
                        title: 'De dónde vino el clima',
                        subtitle:
                            'Open-Meteo, escrito a mano o supuesto porque el servicio no respondió',
                        counts: metrics.climaFuente,
                        group: 'clima_fuente',
                      ),
                      _BreakdownCard(
                        title: 'Clima a la hora de salida',
                        subtitle: 'Categoría con la que decidió el modelo',
                        counts: metrics.clima,
                        group: 'clima',
                        order: const ['despejado', 'lluvia', 'viento_fuerte'],
                      ),
                    ],
                  ),

                  // ── 4. Flota ───────────────────────────────────────────────────
                  const SizedBox(height: 28),
                  const _Seccion(
                    titulo: 'Flota',
                    detalle: 'Vehículos y cuántos pedidos junta cada uno.',
                  ),
                  const SizedBox(height: 12),
                  _ResponsiveGrid(
                    children: [
                      _FleetCard(fleet: metrics.flota),
                      _IndicatorCard(
                        title: 'Consolidación',
                        value: metrics.flota?.pedidosPorVehiculo == null
                            ? '—'
                            : _formatDecimal(
                                metrics.flota!.pedidosPorVehiculo!,
                              ),
                        note: 'Pedidos por vehículo en uso (ahora)',
                        icon: Icons.inventory_2_outlined,
                      ),
                      _IndicatorCard(
                        title: 'Distancia promedio',
                        value: metrics.resumen.kmPromedio == null
                            ? '—'
                            : '${_formatDecimal(metrics.resumen.kmPromedio!)} km',
                        note: 'Del almacén al destino',
                        icon: Icons.route_outlined,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_loading)
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: LinearProgressIndicator(minHeight: 2),
          ),
      ],
    );
  }

  Widget _header(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Resumen de operaciones',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: const Color(0xFF171D3C),
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Pedidos, flota, rutas y desempeño de las entregas.',
                style: TextStyle(color: Color(0xFF687494)),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Actualizar métricas',
          onPressed: _loading ? null : _loadMetrics,
          icon: const Icon(Icons.refresh),
        ),
      ],
    );
  }

  Widget _periodSelector() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final period in _periods)
          ChoiceChip(
            label: Text(period.$2),
            selected: _selectedDays == period.$1,
            onSelected: _loading
                ? null
                : (selected) {
                    if (!selected) return;
                    setState(() => _selectedDays = period.$1);
                    _loadMetrics();
                  },
          ),
        if (_updatedAt != null)
          Text(
            'Actualizado ${_formatTime(_updatedAt!)}',
            style: const TextStyle(color: Color(0xFF687494), fontSize: 12),
          ),
      ],
    );
  }
}

class _InitialError extends StatelessWidget {
  const _InitialError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Reintentar'),
          ),
        ],
      ),
    ),
  );
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF3DC),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      children: [
        const Icon(Icons.warning_amber_rounded, color: Color(0xFF9A5B00)),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            message,
            style: const TextStyle(color: Color(0xFF76500F)),
          ),
        ),
        TextButton(onPressed: onRetry, child: const Text('Reintentar')),
      ],
    ),
  );
}

/// Título de cada sección del dashboard (negocio, decisiones, cómo se calculó, flota).
class _Seccion extends StatelessWidget {
  const _Seccion({required this.titulo, required this.detalle, this.accion});

  final String titulo;
  final String detalle;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titulo,
                style: const TextStyle(
                  color: Color(0xFF171D3C),
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(detalle, style: const TextStyle(color: Color(0xFF687494), fontSize: 13)),
            ],
          ),
        ),
        if (accion != null) accion!,
      ],
    );
  }
}

class _ResponsiveGrid extends StatelessWidget {
  const _ResponsiveGrid({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = constraints.maxWidth >= 900
          ? 3
          : constraints.maxWidth >= 580
          ? 2
          : 1;
      const gap = 16.0;
      final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final child in children) SizedBox(width: width, child: child),
        ],
      );
    },
  );
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.title,
    required this.value,
    required this.detail,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final String detail;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => _DashboardCard(
    child: Row(
      children: [
        CircleAvatar(
          radius: 24,
          backgroundColor: color.withValues(alpha: 0.1),
          child: Icon(icon, color: color),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(color: Color(0xFF687494))),
              const SizedBox(height: 3),
              Text(
                value,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: const Color(0xFF171D3C),
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                detail,
                style: const TextStyle(color: Color(0xFF687494), fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _IndicatorCard extends StatelessWidget {
  const _IndicatorCard({
    required this.title,
    required this.value,
    required this.note,
    required this.icon,
  });

  final String title;
  final String value;
  final String note;
  final IconData icon;

  @override
  Widget build(BuildContext context) => _DashboardCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: AdminLayout.blue, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(color: Color(0xFF687494), fontSize: 13),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          value,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: const Color(0xFF171D3C),
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          note,
          style: const TextStyle(color: Color(0xFF687494), fontSize: 12),
        ),
      ],
    ),
  );
}

class _DashboardCard extends StatelessWidget {
  const _DashboardCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    color: Colors.white,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: Color(0xFFE1E6F2)),
    ),
    child: Padding(padding: const EdgeInsets.all(18), child: child),
  );
}

class _DailyOrdersCard extends StatelessWidget {
  const _DailyOrdersCard({
    required this.days,
    required this.startDate,
    required this.period,
  });

  final List<DailyOrders> days;
  final String? startDate;
  final int period;

  @override
  Widget build(BuildContext context) {
    final maximum = days.fold<int>(
      0,
      (value, day) => day.pedidos > value ? day.pedidos : value,
    );
    final step = days.length > 35 ? 24.0 : 38.0;

    return _DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pedidos por día',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: const Color(0xFF171D3C),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            startDate == null
                ? 'Pedidos creados cada día (hora de México)'
                : 'Pedidos creados cada día desde $startDate (hora de México)',
            style: const TextStyle(color: Color(0xFF687494), fontSize: 12),
          ),
          const SizedBox(height: 18),
          if (days.isEmpty)
            const Text(
              'No hay pedidos para mostrar en este periodo.',
              style: TextStyle(color: Color(0xFF687494)),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                height: 190,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var index = 0; index < days.length; index++)
                      _DayBar(
                        day: days[index],
                        maximum: maximum,
                        width: step,
                        showLabel:
                            index % (days.length > 21 ? 7 : 2) == 0 ||
                            index == days.length - 1,
                        isToday: period == 1,
                      ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 8),
          const Row(
            children: [
              _LegendDot(color: AdminLayout.blue),
              SizedBox(width: 6),
              Text(
                'Pedidos',
                style: TextStyle(color: Color(0xFF687494), fontSize: 12),
              ),
              SizedBox(width: 16),
              _LegendDot(color: Color(0xFF137A3F)),
              SizedBox(width: 6),
              Text(
                'Entregados en el día',
                style: TextStyle(color: Color(0xFF687494), fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DayBar extends StatelessWidget {
  const _DayBar({
    required this.day,
    required this.maximum,
    required this.width,
    required this.showLabel,
    required this.isToday,
  });

  final DailyOrders day;
  final int maximum;
  final double width;
  final bool showLabel;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final fraction = maximum == 0 ? 0.0 : day.pedidos / maximum;
    final deliveredFraction = day.pedidos == 0
        ? 0.0
        : (day.entregados / day.pedidos).clamp(0.0, 1.0);
    final date = DateTime.tryParse(day.dia);
    final label = date == null ? day.dia : '${date.day}/${date.month}';

    return Tooltip(
      message: '$label · ${day.pedidos} pedidos · ${day.entregados} entregados',
      child: SizedBox(
        width: width,
        height: 185,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    height: (130 * fraction).clamp(2.0, 130.0),
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCCE3FD),
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(5),
                      ),
                    ),
                    alignment: Alignment.bottomCenter,
                    child: FractionallySizedBox(
                      heightFactor: deliveredFraction,
                      widthFactor: 1,
                      alignment: Alignment.bottomCenter,
                      child: Container(
                        decoration: const BoxDecoration(
                          color: Color(0xFF137A3F),
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(5),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 18,
                child: Text(
                  showLabel ? (isToday ? 'hoy' : label) : '',
                  maxLines: 1,
                  style: const TextStyle(
                    color: Color(0xFF687494),
                    fontSize: 10,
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

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.counts});

  final Map<String, int> counts;

  static const _statuses = <(String, String, Color)>[
    ('registrado', 'Registrado', Color(0xFF257DE0)),
    ('en_camino', 'En camino', Color(0xFFF47230)),
    ('entregado', 'Entregado', Color(0xFF00A879)),
    ('cancelado', 'Cancelado', Color(0xFFF2A600)),
  ];

  @override
  Widget build(BuildContext context) {
    final total = _statuses.fold<int>(
      0,
      (sum, status) => sum + (counts[status.$1] ?? 0),
    );
    return _DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardHeading(
            title: 'Estado de los pedidos',
            subtitle: 'Cómo van los pedidos del periodo',
          ),
          const SizedBox(height: 14),
          if (total == 0)
            const _EmptyMessage()
          else ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: SizedBox(
                height: 26,
                child: Row(
                  children: [
                    for (final status in _statuses)
                      if ((counts[status.$1] ?? 0) > 0)
                        Expanded(
                          flex: counts[status.$1]!,
                          child: Tooltip(
                            message:
                                '${status.$2}: ${counts[status.$1]} '
                                '(${_formatPercent(counts[status.$1]!, total)})',
                            child: Container(color: status.$3),
                          ),
                        ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            for (final status in _statuses)
              if ((counts[status.$1] ?? 0) > 0)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      _LegendDot(color: status.$3),
                      const SizedBox(width: 7),
                      Expanded(child: Text(status.$2)),
                      Text(
                        '${_formatInteger(counts[status.$1]!)}  '
                        '${_formatPercent(counts[status.$1]!, total)}',
                        style: const TextStyle(color: Color(0xFF687494)),
                      ),
                    ],
                  ),
                ),
          ],
        ],
      ),
    );
  }
}

class _FleetCard extends StatelessWidget {
  const _FleetCard({required this.fleet});

  final DashboardFleet? fleet;

  static const _types = <(String, String)>[
    ('bicicleta', 'Bicicletas'),
    ('moto', 'Motos'),
    ('camioneta', 'Camionetas'),
    ('dron', 'Drones'),
  ];

  @override
  Widget build(BuildContext context) => _DashboardCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _CardHeading(
          title: 'Flota ahora',
          subtitle: fleet?.pedidosPorVehiculo == null
              ? 'Vehículos ocupados (cargando o en ruta) de cada tipo'
              : 'Vehículos ocupados · ${_formatDecimal(fleet!.pedidosPorVehiculo!)} '
                    'pedidos por vehículo en uso',
        ),
        const SizedBox(height: 14),
        if (fleet == null)
          const _EmptyMessage(
            message: 'Flota no respondió: sin datos de vehículos.',
          )
        else
          for (final type in _types)
            if (fleet!.porTipo[type.$1] case final metrics?)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _FleetTypeRow(label: type.$2, metrics: metrics),
              ),
      ],
    ),
  );
}

class _FleetTypeRow extends StatelessWidget {
  const _FleetTypeRow({required this.label, required this.metrics});

  final String label;
  final FleetTypeMetrics metrics;

  @override
  Widget build(BuildContext context) {
    final occupied = metrics.apartado + metrics.enRuta;
    final fraction = metrics.total == 0
        ? 0.0
        : (occupied / metrics.total).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(label)),
            Text(
              '$occupied de ${metrics.total} ocupados',
              style: const TextStyle(color: Color(0xFF687494), fontSize: 12),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: fraction,
            minHeight: 8,
            backgroundColor: const Color(0xFFCCE3FD),
            color: fraction >= .8 ? const Color(0xFFF2A600) : AdminLayout.blue,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${metrics.enRuta} en ruta · ${metrics.apartado} cargando · '
          '${metrics.disponible} libres'
          '${metrics.mantenimiento > 0 ? ' · ${metrics.mantenimiento} en mantenimiento' : ''}'
          ' · ${_formatInteger(metrics.pedidos)} pedido(s) a bordo',
          style: const TextStyle(color: Color(0xFF687494), fontSize: 11),
        ),
      ],
    );
  }
}

class _BreakdownCard extends StatelessWidget {
  const _BreakdownCard({
    required this.title,
    required this.subtitle,
    required this.counts,
    required this.group,
    this.order = const [],
  });

  final String title;
  final String subtitle;
  final Map<String, int> counts;
  final String group;
  final List<String> order;

  @override
  Widget build(BuildContext context) {
    final entries = counts.entries.where((entry) => entry.value > 0).toList();
    if (order.isNotEmpty) {
      entries.sort((a, b) {
        final aIndex = order.indexOf(a.key);
        final bIndex = order.indexOf(b.key);
        if (aIndex == -1 && bIndex == -1) return b.value.compareTo(a.value);
        if (aIndex == -1) return 1;
        if (bIndex == -1) return -1;
        return aIndex.compareTo(bIndex);
      });
    } else {
      entries.sort((a, b) => b.value.compareTo(a.value));
    }
    final total = entries.fold<int>(0, (sum, entry) => sum + entry.value);
    final maximum = entries.fold<int>(
      0,
      (value, entry) => entry.value > value ? entry.value : value,
    );

    return _DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardHeading(title: title, subtitle: subtitle),
          const SizedBox(height: 14),
          if (entries.isEmpty)
            const _EmptyMessage()
          else
            for (final entry in entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    SizedBox(
                      width: 100,
                      child: Text(
                        _labelFor(group, entry.key),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: const BorderRadius.horizontal(
                          right: Radius.circular(5),
                        ),
                        child: LinearProgressIndicator(
                          value: maximum == 0 ? 0 : entry.value / maximum,
                          minHeight: 14,
                          backgroundColor: const Color(0xFFE8F0FE),
                          color: AdminLayout.blue,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 68,
                      child: Text(
                        '${_formatInteger(entry.value)} '
                        '(${_formatPercent(entry.value, total)})',
                        textAlign: TextAlign.end,
                        style: const TextStyle(
                          color: Color(0xFF687494),
                          fontSize: 11,
                        ),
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

class _CardHeading extends StatelessWidget {
  const _CardHeading({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: const Color(0xFF171D3C),
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 3),
      Text(
        subtitle,
        style: const TextStyle(color: Color(0xFF687494), fontSize: 12),
      ),
    ],
  );
}

class _EmptyMessage extends StatelessWidget {
  const _EmptyMessage({this.message = 'Sin pedidos en el periodo.'});

  final String message;

  @override
  Widget build(BuildContext context) => Text(
    message,
    style: const TextStyle(color: Color(0xFF687494), fontSize: 13),
  );
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 10,
    height: 10,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(3),
    ),
  );
}

String _labelFor(String group, String key) {
  final labels = switch (group) {
    'medio' => const {
      'bicicleta': 'Bicicleta',
      'moto': 'Moto',
      'camioneta': 'Camioneta',
      'dron': 'Dron',
    },
    'ruta' => const {
      'openrouteservice': 'ORS',
      'dijkstra': 'Dijkstra propio',
      'linea_recta': 'Línea recta (dron)',
      'estimado': 'Estimado',
      'sin_plan': 'Sin plan',
    },
    'clima' => const {
      'despejado': 'Despejado',
      'lluvia': 'Lluvia',
      'viento_fuerte': 'Viento fuerte',
    },
    'clima_fuente' => const {
      'open-meteo': 'Open-Meteo',
      'manual': 'A mano',
      'supuesto': 'Supuesto',
    },
    'prioridad' => const {
      'normal': 'Normal',
      'mismo_dia': 'Mismo día',
      'express': 'Express',
    },
    'motor' => const {'ors': 'ORS', 'dijkstra': 'Dijkstra'},
    _ => const <String, String>{},
  };
  return labels[key] ?? (key == 'sin_dato' ? 'Sin dato' : key);
}

String _formatInteger(int value) {
  final digits = value.toString();
  final buffer = StringBuffer();
  for (var index = 0; index < digits.length; index++) {
    if (index > 0 && (digits.length - index) % 3 == 0) buffer.write(',');
    buffer.write(digits[index]);
  }
  return buffer.toString();
}

String _formatCurrency(num? value) {
  if (value == null) return '—';
  final hasDecimals = value % 1 != 0;
  final raw = value.toStringAsFixed(hasDecimals ? 2 : 0);
  final parts = raw.split('.');
  final whole = _formatInteger(int.tryParse(parts.first) ?? value.toInt());
  return '\$$whole${parts.length == 2 ? '.${parts[1]}' : ''}';
}

String _formatDecimal(num value) {
  final raw = value.toStringAsFixed(2);
  return raw.replaceFirst(RegExp(r'\.?0+$'), '');
}

String _formatPercent(int value, int total) =>
    total == 0 ? '—' : '${(value / total * 100).round()}%';

String _formatDuration(num? minutes) {
  if (minutes == null) return '—';
  if (minutes < 1) return '< 1 min';
  if (minutes < 90) return '${minutes.round()} min';
  final hours = minutes / 60;
  if (hours < 48) return '${hours.toStringAsFixed(1)} h';
  return '${(hours / 24).toStringAsFixed(1)} días';
}

String _formatTime(DateTime value) =>
    '${value.hour.toString().padLeft(2, '0')}:'
    '${value.minute.toString().padLeft(2, '0')}';
