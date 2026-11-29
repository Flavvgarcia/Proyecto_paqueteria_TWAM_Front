import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/operador_session.dart';
import '../../data/pedidos/models/pedido.dart';
import '../../data/pedidos/service/pedido_service.dart';
import '../../widgets/admin_layout.dart';
import '../../widgets/repartidor_layout.dart';

class RepartidorPedidosScreen extends StatefulWidget {
  const RepartidorPedidosScreen({super.key});

  @override
  State<RepartidorPedidosScreen> createState() =>
      _RepartidorPedidosScreenState();
}

class _RepartidorPedidosScreenState extends State<RepartidorPedidosScreen> {
  final PedidoService _service = PedidoService();
  final TextEditingController _searchController = TextEditingController();
  bool _loading = true;
  String? _error;
  List<Pedido> _pedidos = [];
  String _selectedPriority = 'todos';
  String _selectedSort = 'none';
  bool _showPendingAndEnRoute = false;

  static const _priorities = <(String, String)>[
    ('todos', 'Todos'),
    ('mismo_dia', 'Mismo día'),
    ('express', 'Express'),
    ('normal', 'Normal'),
  ];

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final pedidos = await _service.listar();
      if (mounted) setState(() => _pedidos = pedidos);
    } catch (error) {
      if (mounted) setState(() => _error = _errorMessage(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _errorMessage(Object error) {
    if (error is DioException && error.response?.statusCode == 403) {
      OperadorSession.end();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go('/repartidor/login');
      });
      return 'La sesión ya no es válida. Inicia sesión nuevamente.';
    }
    if (error is DioException && error.response?.statusCode != null) {
      return 'Error HTTP ${error.response!.statusCode}.';
    }
    if (error is DioException &&
        error.type == DioExceptionType.connectionError) {
      return 'No se pudo conectar con el servidor.';
    }
    return error.toString();
  }

  String _statusLabel(String status) {
    switch (status.trim().toLowerCase().replaceAll(' ', '_')) {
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

  String _normalizeStatus(String status) =>
      status.trim().toLowerCase().replaceAll(' ', '_');

  bool _isPendingOrEnRoute(Pedido pedido) => const {
    'registrado',
    'en_camino',
  }.contains(_normalizeStatus(pedido.estado));

  String _priorityLabel(String? priority) {
    switch (priority?.trim().toLowerCase().replaceAll(' ', '_')) {
      case 'mismo_dia':
        return 'Mismo día';
      case 'express':
        return 'Express';
      case 'normal':
        return 'Normal';
      default:
        return 'Sin prioridad';
    }
  }

  List<Pedido> get _filteredPedidos {
    final query = _searchController.text.trim().toLowerCase();
    final pedidos = _pedidos.where((pedido) {
      final matchesFolio =
          query.isEmpty || pedido.folio.toLowerCase().contains(query);
      final matchesPriority =
          _selectedPriority == 'todos' || pedido.prioridad == _selectedPriority;
      final matchesStatus =
          !_showPendingAndEnRoute || _isPendingOrEnRoute(pedido);
      return matchesFolio && matchesPriority && matchesStatus;
    }).toList();

    switch (_selectedSort) {
      case 'distance':
        pedidos.sort((a, b) {
          final distanceA = a.distanciaKm ?? double.infinity;
          final distanceB = b.distanciaKm ?? double.infinity;
          return distanceA.compareTo(distanceB);
        });
      case 'priority':
        pedidos.sort(
          (a, b) =>
              _priorityRank(a.prioridad).compareTo(_priorityRank(b.prioridad)),
        );
    }
    return pedidos;
  }

  int _priorityRank(String? priority) => switch (priority) {
    'mismo_dia' => 0,
    'express' => 1,
    'normal' => 2,
    _ => 3,
  };

  int _countPedidosForPriority(String priority) {
    final query = _searchController.text.trim().toLowerCase();
    return _pedidos.where((pedido) {
      final matchesFolio =
          query.isEmpty || pedido.folio.toLowerCase().contains(query);
      return matchesFolio &&
          (priority == 'todos' || pedido.prioridad == priority);
    }).length;
  }

  int _countPendingAndEnRoute() {
    final query = _searchController.text.trim().toLowerCase();
    return _pedidos.where((pedido) {
      final matchesFolio =
          query.isEmpty || pedido.folio.toLowerCase().contains(query);
      return matchesFolio && _isPendingOrEnRoute(pedido);
    }).length;
  }

  @override
  Widget build(BuildContext context) {
    return RepartidorLayout(
      currentRoute: '/repartidor/pedidos',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 760;
          final pedidos = _filteredPedidos;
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
                            'Pedidos',
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(
                                  color: const Color(0xFF171D3C),
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${_pedidos.length} pedidos registrados',
                            style: const TextStyle(
                              color: Color(0xFF687494),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Actualizar pedidos',
                      onPressed: _loading ? null : _cargar,
                      icon: const Icon(Icons.refresh),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: compact ? constraints.maxWidth - 36 : 294,
                      child: TextField(
                        controller: _searchController,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'Buscar por folio',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _searchController.text.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Limpiar búsqueda',
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() {});
                                  },
                                  icon: const Icon(Icons.close),
                                ),
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Color(0xFFE1E6F2),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Color(0xFFE1E6F2),
                            ),
                          ),
                        ),
                      ),
                    ),
                    ..._priorities.map((priority) {
                      final selected = _selectedPriority == priority.$1;
                      return ChoiceChip(
                        label: Text(
                          '${priority.$2} ${_countPedidosForPriority(priority.$1)}',
                        ),
                        selected: selected,
                        showCheckmark: false,
                        onSelected: (_) =>
                            setState(() => _selectedPriority = priority.$1),
                        selectedColor: AdminLayout.blue,
                        backgroundColor: Colors.white,
                        side: BorderSide(
                          color: selected
                              ? AdminLayout.blue
                              : const Color(0xFFE1E6F2),
                        ),
                        labelStyle: TextStyle(
                          color: selected
                              ? Colors.white
                              : const Color(0xFF20284A),
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          fontSize: 14,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 14,
                        ),
                      );
                    }),
                    ChoiceChip(
                      label: Text(
                        'Pendientes ${_countPendingAndEnRoute()}',
                      ),
                      selected: _showPendingAndEnRoute,
                      showCheckmark: false,
                      onSelected: (selected) =>
                          setState(() => _showPendingAndEnRoute = selected),
                      selectedColor: AdminLayout.blue,
                      backgroundColor: Colors.white,
                      side: BorderSide(
                        color: _showPendingAndEnRoute
                            ? AdminLayout.blue
                            : const Color(0xFFE1E6F2),
                      ),
                      labelStyle: TextStyle(
                        color: _showPendingAndEnRoute
                            ? Colors.white
                            : const Color(0xFF20284A),
                        fontWeight: _showPendingAndEnRoute
                            ? FontWeight.w700
                            : FontWeight.w500,
                        fontSize: 14,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 14,
                      ),
                    ),
                    Container(
                      width: compact ? constraints.maxWidth - 36 : 270,
                      height: 50,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(
                          color: const Color(0xFFE1E3F3),
                          width: 1.5,
                        ),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedSort,
                          isExpanded: true,
                          icon: const Icon(
                            Icons.arrow_drop_down,
                            color: Colors.black,
                            size: 24,
                          ),
                          style: const TextStyle(
                            color: Color(0xFF171D3C),
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                          dropdownColor: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _selectedSort = value);
                            }
                          },
                          items: const [
                            DropdownMenuItem(
                              value: 'none',
                              child: Text('Orden original'),
                            ),
                            DropdownMenuItem(
                              value: 'distance',
                              child: Text('Distancia: más cerca'),
                            ),
                            DropdownMenuItem(
                              value: 'priority',
                              child: Text('Prioridad: mismo día primero'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                if (_loading)
                  const SizedBox(
                    height: 280,
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_error != null)
                  _CourierMessage(message: _error!, onRetry: _cargar)
                else if (pedidos.isEmpty)
                  _CourierMessage(
                    message: _pedidos.isEmpty
                        ? 'No hay pedidos disponibles.'
                        : 'No se encontraron pedidos con esos filtros.',
                  )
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
                        for (
                          var index = 0;
                          index < pedidos.length;
                          index++
                        ) ...[
                          Material(
                            color: Colors.white,
                            child: ListTile(
                              onTap: () => context.go(
                                '/repartidor/pedidos/${Uri.encodeComponent(pedidos[index].folio)}',
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 8,
                              ),
                              leading: const CircleAvatar(
                                backgroundColor: Color(0xFFE9EDFF),
                                child: Icon(
                                  Icons.inventory_2_outlined,
                                  color: AdminLayout.blue,
                                ),
                              ),
                              title: Text(
                                pedidos[index].folio,
                                style: const TextStyle(
                                  color: Color(0xFF20284A),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Row(
                                children: [
                                  _PriorityBadge(
                                    label: _priorityLabel(
                                      pedidos[index].prioridad,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      '· ${pedidos[index].distanciaKm == null ? 'Distancia no disponible' : '${pedidos[index].distanciaKm!.toStringAsFixed(2)} km'}',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              trailing: _CourierStatusBadge(
                                label: _statusLabel(pedidos[index].estado),
                              ),
                            ),
                          ),
                          if (index != pedidos.length - 1)
                            const Divider(height: 1, color: Color(0xFFE7EAF2)),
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

class _CourierMessage extends StatelessWidget {
  const _CourierMessage({required this.message, this.onRetry});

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
          if (onRetry != null) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
        ],
      ),
    );
  }
}

class _PriorityBadge extends StatelessWidget {
  const _PriorityBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (label) {
      'Mismo día' => (const Color(0xFFFFE3DF), const Color(0xFFC63827)),
      'Express' => (const Color(0xFFFFF1CC), const Color(0xFF946200)),
      'Normal' => (const Color(0xFFDDF5EB), const Color(0xFF087A50)),
      _ => (const Color(0xFFE9ECF3), const Color(0xFF687494)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _CourierStatusBadge extends StatelessWidget {
  const _CourierStatusBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (label) {
      'En camino' => (const Color(0xFFE3EDFF), const Color(0xFF2857B2)),
      'Entregado' => (const Color(0xFFDDF5EB), const Color(0xFF087A50)),
      'Cancelado' => (const Color(0xFFFFE3DF), const Color(0xFFC63827)),
      _ => (const Color(0xFFFFEBD6), const Color(0xFF9B5100)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
