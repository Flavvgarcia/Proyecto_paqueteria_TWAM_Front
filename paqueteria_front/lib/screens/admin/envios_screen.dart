import 'dart:convert';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/tema.dart';
import '../../data/pedidos/models/pedido.dart';
import '../../data/pedidos/models/pedido_create_request.dart';
import '../../data/pedidos/models/pedido_detalle.dart';
import '../../data/pedidos/service/pedido_service.dart';
import '../../widgets/admin_layout.dart';
import '../../widgets/comunes/chip_fuente.dart';
import '../../widgets/leaflet_map.dart';

class EnviosScreen extends StatefulWidget {
  const EnviosScreen({super.key});

  @override
  State<EnviosScreen> createState() => _EnviosScreenState();
}

class _EnviosScreenState extends State<EnviosScreen> {
  final PedidoService _service = PedidoService();
  final List<Pedido> _pedidos = [];
  final TextEditingController _searchController = TextEditingController();
  bool _loading = true;
  String? _error;
  String _selectedStatus = 'todos';

  static const _statuses = <(String, String)>[
    ('todos', 'Todos'),
    ('registrado', 'Registrado'),
    ('en_camino', 'En camino'),
    ('entregado', 'Entregado'),
    ('cancelado', 'Cancelado'),
  ];

  @override
  void initState() {
    super.initState();
    _cargarPedidos();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _cargarPedidos() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final pedidos = await _service.listar();
      if (!mounted) return;
      setState(() {
        _pedidos
          ..clear()
          ..addAll(pedidos);
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = _errorMessage(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Pedido> get _filteredPedidos {
    final query = _searchController.text.trim().toLowerCase();
    return _pedidos.where((pedido) {
      final matchesFolio =
          query.isEmpty || pedido.folio.toLowerCase().contains(query);
      final matchesStatus =
          _selectedStatus == 'todos' ||
          _normalizeStatus(pedido.estado) == _selectedStatus;
      return matchesFolio && matchesStatus;
    }).toList();
  }

  int _countPedidosForStatus(String status) {
    final query = _searchController.text.trim().toLowerCase();
    return _pedidos.where((pedido) {
      final matchesFolio =
          query.isEmpty || pedido.folio.toLowerCase().contains(query);
      final matchesStatus =
          status == 'todos' || _normalizeStatus(pedido.estado) == status;
      return matchesFolio && matchesStatus;
    }).length;
  }

  String _normalizeStatus(String status) =>
      status.trim().toLowerCase().replaceAll(' ', '_');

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
        return status.isEmpty ? 'Registrado' : status;
    }
  }

  String _vehicleLabel(String vehicle) {
    switch (vehicle.trim().toLowerCase()) {
      case 'moto':
        return 'Motocicleta';
      case 'camioneta':
        return 'Camioneta';
      case 'bicicleta':
        return 'Bicicleta';
      case 'dron':
        return 'Dron';
      case '':
        return 'Sin vehículo';
      default:
        return vehicle;
    }
  }

  /// Crea el pedido y abre su detalle, para ver de inmediato cómo se decidió todo.
  Future<void> _crearPedido() async {
    final folio = await mostrarNuevoPedido(context, _service);
    if (folio == null || !mounted) return;
    if (folio.isEmpty) {
      await _cargarPedidos();
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Pedido $folio creado')),
    );
    context.go('/envios/$folio');
  }

  String _errorMessage(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['message'] is String) {
        return data['message'] as String;
      }
      if (error.type == DioExceptionType.connectionError) {
        return 'No se pudo conectar con el servidor: ${error.message}';
      }
      if (error.response?.statusCode != null) {
        return 'Error HTTP ${error.response!.statusCode}';
      }
    }
    return error.toString();
  }

  void _abrirDetalles(Pedido pedido) {
    context.go('/envios/${Uri.encodeComponent(pedido.folio)}');
  }

  @override
  Widget build(BuildContext context) {
    return AdminLayout(
      currentRoute: '/envios',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 760;
          final pedidos = _filteredPedidos;
          final heading = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Envíos activos',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: const Color(0xFF171D3C),
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${_pedidos.length} ${_pedidos.length == 1 ? 'envío' : 'envíos'} registrados',
                style: const TextStyle(color: Color(0xFF687494), fontSize: 13),
              ),
            ],
          );
          final createButton = FilledButton.icon(
            onPressed: _crearPedido,
            icon: const Icon(Icons.add),
            label: const Text('Nuevo envío'),
            style: FilledButton.styleFrom(
              backgroundColor: AdminLayout.blue,
              foregroundColor: Colors.white,
              elevation: 0,
              minimumSize: const Size(0, 42),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          );
          return SingleChildScrollView(
            padding: EdgeInsets.all(compact ? 18 : 34),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (compact)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      heading,
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerRight,
                        child: createButton,
                      ),
                    ],
                  )
                else
                  Row(
                    children: [
                      Expanded(child: heading),
                      createButton,
                    ],
                  ),
                const SizedBox(height: 24),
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
                          hintStyle: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                            color: Color(0xFFA0A7C2),
                          ),
                          prefixIcon: const Padding(
                            padding: EdgeInsets.only(left: 12, right: 8),
                            child: Icon(Icons.search),
                          ),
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
                    ..._statuses.map((status) {
                      final selected = _selectedStatus == status.$1;
                      return ChoiceChip(
                        label: Text(
                          '${status.$2} ${_countPedidosForStatus(status.$1)}',
                        ),
                        selected: selected,
                        showCheckmark: false,
                        onSelected: (_) =>
                            setState(() => _selectedStatus = status.$1),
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
                    IconButton(
                      tooltip: 'Actualizar lista',
                      onPressed: _loading ? null : _cargarPedidos,
                      icon: const Icon(Icons.refresh),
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
                  _MessagePanel(
                    icon: Icons.cloud_off_outlined,
                    message: _error!,
                    action: TextButton.icon(
                      onPressed: _cargarPedidos,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Reintentar'),
                    ),
                  )
                else if (pedidos.isEmpty)
                  _MessagePanel(
                    icon: Icons.inventory_2_outlined,
                    message: _pedidos.isEmpty
                        ? 'No hay envíos registrados'
                        : 'No se encontraron envíos con esos filtros',
                  )
                else
                  _PedidosTable(
                    pedidos: pedidos,
                    compact: compact,
                    vehicleLabel: _vehicleLabel,
                    statusLabel: _statusLabel,
                    onOpen: _abrirDetalles,
                  ),
                const SizedBox(height: 16),
                Text(
                  'Mostrando ${pedidos.length} de ${_pedidos.length} envíos',
                  style: const TextStyle(
                    color: Color(0xFF687494),
                    fontSize: 12,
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

/// La lista de envíos. Cada fila responde de un vistazo: qué es, en qué va, cuánto pesa,
/// con qué se calculó la ruta, cuánto cuesta y en qué estado está.
class _PedidosTable extends StatelessWidget {
  const _PedidosTable({
    required this.pedidos,
    required this.compact,
    required this.vehicleLabel,
    required this.statusLabel,
    required this.onOpen,
  });

  final List<Pedido> pedidos;
  final bool compact;
  final String Function(String) vehicleLabel;
  final String Function(String) statusLabel;
  final ValueChanged<Pedido> onOpen;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Tema.tarjeta,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Tema.radio),
        side: const BorderSide(color: Tema.borde),
      ),
      child: Column(
        children: [
          if (!compact) const _TableHeader(),
          for (var index = 0; index < pedidos.length; index++) ...[
            compact
                ? _CompactPedidoRow(
                    pedido: pedidos[index],
                    statusLabel: statusLabel(pedidos[index].estado),
                    onOpen: () => onOpen(pedidos[index]),
                  )
                : _WidePedidoRow(
                    pedido: pedidos[index],
                    statusLabel: statusLabel(pedidos[index].estado),
                    onOpen: () => onOpen(pedidos[index]),
                  ),
            if (index != pedidos.length - 1)
              const Divider(height: 1, color: Tema.borde),
          ],
        ],
      ),
    );
  }
}

// Anchos relativos de las columnas (los usan el encabezado y las filas).
const _colFolio = 3, _colMedio = 3, _colPaquete = 3, _colRuta = 3, _colTarifa = 2, _colEstado = 2;

class _TableHeader extends StatelessWidget {
  const _TableHeader();

  @override
  Widget build(BuildContext context) {
    Widget col(int flex, String texto, {TextAlign align = TextAlign.left}) => Expanded(
      flex: flex,
      child: Text(texto.toUpperCase(), textAlign: align, style: Tema.etiqueta.copyWith(letterSpacing: 0.6)),
    );
    return Container(
      color: Tema.suave,
      padding: const EdgeInsets.fromLTRB(20, 12, 36, 12),
      child: Row(
        children: [
          col(_colFolio, 'Envío'),
          col(_colMedio, 'Medio y vehículo'),
          col(_colPaquete, 'Paquete'),
          col(_colRuta, 'Ruta'),
          col(_colTarifa, 'Tarifa', align: TextAlign.right),
          const SizedBox(width: 16),
          col(_colEstado, 'Estado'),
        ],
      ),
    );
  }
}

class _WidePedidoRow extends StatelessWidget {
  const _WidePedidoRow({
    required this.pedido,
    required this.statusLabel,
    required this.onOpen,
  });

  final Pedido pedido;
  final String statusLabel;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final km = pedido.distanciaKm;
    final total = pedido.total;
    return InkWell(
      onTap: onOpen,
      hoverColor: Tema.suave,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 12, 14),
        child: Row(
          children: [
            Expanded(flex: _colFolio, child: _FolioCelda(pedido: pedido)),
            Expanded(flex: _colMedio, child: _MedioCelda(pedido: pedido)),
            Expanded(flex: _colPaquete, child: _PaqueteCelda(pedido: pedido)),
            Expanded(
              flex: _colRuta,
              child: Row(
                children: [
                  Text(
                    km == null ? '—' : '${formatoNumero(km)} km',
                    style: const TextStyle(color: Tema.texto, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(width: 8),
                  if (pedido.fuenteRuta != null) Flexible(child: ChipFuente(pedido.fuenteRuta)),
                ],
              ),
            ),
            Expanded(
              flex: _colTarifa,
              child: Text(
                total == null ? '—' : '\$${formatoNumero(total)}',
                textAlign: TextAlign.right,
                style: const TextStyle(color: Tema.texto, fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              flex: _colEstado,
              child: Align(
                alignment: Alignment.centerLeft,
                child: _StatusBadge(label: statusLabel),
              ),
            ),
            const Icon(Icons.chevron_right, color: Tema.textoSuave),
          ],
        ),
      ),
    );
  }
}

class _CompactPedidoRow extends StatelessWidget {
  const _CompactPedidoRow({
    required this.pedido,
    required this.statusLabel,
    required this.onOpen,
  });

  final Pedido pedido;
  final String statusLabel;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final km = pedido.distanciaKm;
    final total = pedido.total;
    return InkWell(
      onTap: onOpen,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: _FolioCelda(pedido: pedido)),
                      if (total != null)
                        Text('\$${formatoNumero(total)}',
                            style: const TextStyle(color: Tema.texto, fontWeight: FontWeight.w800)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 14,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _MedioCelda(pedido: pedido),
                      _PaqueteCelda(pedido: pedido),
                      if (km != null) Text('${formatoNumero(km)} km', style: Tema.cuerpo),
                      if (pedido.fuenteRuta != null) ChipFuente(pedido.fuenteRuta),
                      _StatusBadge(label: statusLabel),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Tema.textoSuave),
          ],
        ),
      ),
    );
  }
}

class _FolioCelda extends StatelessWidget {
  const _FolioCelda({required this.pedido});

  final Pedido pedido;

  @override
  Widget build(BuildContext context) {
    final fecha = pedido.creadoEn;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                pedido.folio,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Tema.texto, fontWeight: FontWeight.w800, fontSize: 14),
              ),
            ),
            if (pedido.planB) ...[
              const SizedBox(width: 6),
              Tooltip(
                message: 'Plan B: el modelo no respondió y se usó el medio por defecto',
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: Tema.avisoFondo, borderRadius: BorderRadius.circular(6)),
                  child: const Text('Plan B', style: TextStyle(color: Tema.aviso, fontSize: 10, fontWeight: FontWeight.w800)),
                ),
              ),
            ],
          ],
        ),
        if (fecha != null)
          Text(
            '${fecha.day.toString().padLeft(2, '0')}/${fecha.month.toString().padLeft(2, '0')} · '
            '${fecha.hour.toString().padLeft(2, '0')}:${fecha.minute.toString().padLeft(2, '0')}',
            style: Tema.etiqueta,
          ),
      ],
    );
  }
}

class _MedioCelda extends StatelessWidget {
  const _MedioCelda({required this.pedido});

  final Pedido pedido;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(
          radius: 15,
          backgroundColor: Tema.infoFondo,
          child: Icon(iconoMedio(pedido.medio), size: 16, color: Tema.azul),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(nombreMedio(pedido.medio),
                  style: const TextStyle(color: Tema.texto, fontWeight: FontWeight.w600)),
              Text(pedido.vehiculo ?? 'sin asignar', style: Tema.etiqueta, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ],
    );
  }
}

class _PaqueteCelda extends StatelessWidget {
  const _PaqueteCelda({required this.pedido});

  final Pedido pedido;

  @override
  Widget build(BuildContext context) {
    final peso = pedido.pesoKg;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          peso == null ? '—' : '${formatoNumero(peso, decimales: 2)} kg',
          style: const TextStyle(color: Tema.texto),
        ),
        if (pedido.fragil) ...[
          const SizedBox(width: 6),
          const Tooltip(message: 'Frágil', child: Icon(Icons.wine_bar_outlined, size: 16, color: Tema.aviso)),
        ],
        if (pedido.refrigerado) ...[
          const SizedBox(width: 6),
          const Tooltip(message: 'Refrigerado', child: Icon(Icons.ac_unit, size: 16, color: Tema.azul)),
        ],
        if (pedido.prioridad != null && pedido.prioridad != 'normal') ...[
          const SizedBox(width: 6),
          Text(nombrePrioridad(pedido.prioridad), style: Tema.etiqueta),
        ],
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final (background, foreground, icon) = switch (label) {
      'En camino' => (
        const Color(0xFFE3EDFF),
        const Color(0xFF2857B2),
        Icons.circle,
      ),
      'Entregado' => (
        const Color(0xFFDDF5EB),
        const Color(0xFF087A50),
        Icons.check_circle,
      ),
      'Cancelado' => (
        const Color(0xFFFFE3DF),
        const Color(0xFFC63827),
        Icons.cancel,
      ),
      _ => (const Color(0xFFFFEBD6), const Color(0xFF9B5100), Icons.circle),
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
          Icon(icon, size: 8, color: foreground),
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

class _MessagePanel extends StatelessWidget {
  const _MessagePanel({required this.icon, required this.message, this.action});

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

class _FormFieldLabel extends StatelessWidget {
  const _FormFieldLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        color: Color(0xFF20284A),
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

/// Abre el formulario de nuevo pedido. Lo usan el admin (Envíos) y el cliente (Mis pedidos).
/// Regresa el folio del pedido creado (o null si se cerró sin crear).
Future<String?> mostrarNuevoPedido(BuildContext context, PedidoService service) async {
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _PedidoCreateDialog(
      onSubmit: (request, idempotencyKey) =>
          service.crear(request, idempotencyKey: idempotencyKey),
    ),
  );
}

class _PedidoCreateDialog extends StatefulWidget {
  const _PedidoCreateDialog({required this.onSubmit});

  final Future<String?> Function(
    PedidoCreateRequest request,
    String idempotencyKey,
  )
  onSubmit;

  @override
  State<_PedidoCreateDialog> createState() => _PedidoCreateDialogState();
}

class _PedidoCreateDialogState extends State<_PedidoCreateDialog> {
  final _formKey = GlobalKey<FormState>();
  final _peso = TextEditingController();
  final _largo = TextEditingController();
  final _ancho = TextEditingController();
  final _alto = TextEditingController();
  final _valorDeclarado = TextEditingController();
  bool _fragil = false;
  bool _refrigerado = false;
  String _prioridad = 'normal';
  String _zonaDestino = 'centro';
  String _trafico = 'medio';
  String _clima = 'auto';
  String _modelo = 'arbol';
  String _motor = 'ors';
  // A qué hora sale el paquete (0-23). Cambia el clima que se consulta y si el dron puede
  // volar (de noche no). Por defecto, la hora actual.
  String _horaSalida = '${DateTime.now().hour}';
  CoordenadaPedido? _destino;
  bool _submitting = false;
  String? _error;
  String? _lastPayload;
  String? _idempotencyKey;

  static const _mapCenter = CoordenadaPedido(
    latitude: 19.7024,
    longitude: -101.1923,
  );
  static const _prioridades = ['normal', 'express', 'mismo_dia'];
  static const _zonas = ['centro', 'residencial', 'periferia', 'rural'];
  static const _traficos = ['bajo', 'medio', 'alto'];
  static const _climas = ['auto', 'despejado', 'lluvia', 'viento_fuerte'];
  static const _modelos = ['arbol', 'bosque', 'red'];
  static const _motores = ['ors', 'dijkstra'];
  static final _horas = List.generate(24, (hora) => '$hora');

  @override
  void dispose() {
    _peso.dispose();
    _largo.dispose();
    _ancho.dispose();
    _alto.dispose();
    _valorDeclarado.dispose();
    super.dispose();
  }

  String? _validateNumber(
    String? value, {
    required String label,
    required double minimum,
    required double maximum,
    bool allowZero = false,
  }) {
    final number = double.tryParse(value?.trim() ?? '');
    if (number == null || !number.isFinite) return 'Ingresa $label válido';
    if (allowZero ? number < minimum : number <= minimum) {
      return allowZero
          ? '$label debe ser al menos $minimum'
          : '$label debe ser mayor que $minimum';
    }
    if (number > maximum) return '$label no puede superar $maximum';
    return null;
  }

  String _generateIdempotencyKey() {
    final random = math.Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0F) | 0x40;
    bytes[8] = (bytes[8] & 0x3F) | 0x80;
    final hex = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
        '${hex.substring(20)}';
  }

  String _errorMessage(Object error) {
    if (error is DioException) {
      final response = error.response?.data;
      if (response is Map && response['message'] is String) {
        return response['message'] as String;
      }
      if (error.response?.statusCode != null) {
        return 'Error HTTP ${error.response!.statusCode}. Intenta de nuevo.';
      }
      if (error.type == DioExceptionType.connectionError) {
        return 'No se pudo conectar con el servidor. Puedes reintentar.';
      }
    }
    return 'No se pudo crear el pedido: $error';
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    if (_destino == null) {
      setState(() => _error = 'Selecciona el destino en el mapa.');
      return;
    }

    final request = PedidoCreateRequest(
      pesoKg: double.parse(_peso.text.trim()),
      largoCm: double.parse(_largo.text.trim()),
      anchoCm: double.parse(_ancho.text.trim()),
      altoCm: double.parse(_alto.text.trim()),
      valorDeclaradoMxn: double.parse(_valorDeclarado.text.trim()),
      horaSalida: int.parse(_horaSalida),
      fragil: _fragil,
      refrigerado: _refrigerado,
      prioridad: _prioridad,
      zonaDestino: _zonaDestino,
      trafico: _trafico,
      destinoLat: _destino!.latitude,
      destinoLng: _destino!.longitude,
      clima: _clima,
      motor: _motor,
      modelo: _modelo,
    );
    final payload = jsonEncode(request.toJson());
    if (payload != _lastPayload || _idempotencyKey == null) {
      _lastPayload = payload;
      _idempotencyKey = _generateIdempotencyKey();
    }

    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final folio = await widget.onSubmit(request, _idempotencyKey!);
      // Sin folio (respuesta rara) igual se cierra: la lista se recarga y ahí aparece.
      if (mounted) Navigator.of(context).pop(folio ?? '');
    } catch (error) {
      if (mounted) setState(() => _error = _errorMessage(error));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Widget _numberField({
    required String label,
    required TextEditingController controller,
    required double maximum,
    bool allowZero = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FormFieldLabel(label),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: const TextStyle(color: Color(0xFF20284A), fontSize: 14),
          decoration: _formInputDecoration(),
          validator: (value) => _validateNumber(
            value,
            label: label,
            minimum: 0,
            maximum: maximum,
            allowZero: allowZero,
          ),
        ),
      ],
    );
  }

  Widget _dropdownField({
    required String label,
    required String value,
    required List<String> options,
    required ValueChanged<String?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FormFieldLabel(label),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: value,
          decoration: _formInputDecoration(),
          style: const TextStyle(color: Color(0xFF20284A), fontSize: 14),
          icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF20284A)),
          items: options
              .map(
                (option) => DropdownMenuItem(
                  value: option,
                  child: Text(_optionLabel(option)),
                ),
              )
              .toList(),
          onChanged: _submitting ? null : onChanged,
        ),
      ],
    );
  }

  InputDecoration _formInputDecoration() {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFDCE3F2)),
    );
    return InputDecoration(
      filled: true,
      fillColor: Colors.white,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      constraints: const BoxConstraints(minHeight: 48),
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: AdminLayout.blue, width: 1.5),
      ),
      errorBorder: border.copyWith(
        borderSide: const BorderSide(color: Color(0xFFC63827)),
      ),
      focusedErrorBorder: border.copyWith(
        borderSide: const BorderSide(color: Color(0xFFC63827), width: 1.5),
      ),
    );
  }

  Widget _flagCheckbox(String label, bool value, ValueChanged<bool> onChanged) {
    return InkWell(
      onTap: _submitting ? null : () => onChanged(!value),
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.only(right: 20, top: 2, bottom: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Checkbox(
              value: value,
              onChanged: _submitting
                  ? null
                  : (checked) => onChanged(checked ?? false),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
              side: const BorderSide(color: Color(0xFF303030), width: 1.5),
              activeColor: AdminLayout.blue,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                color: Color(0xFF20284A),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _optionLabel(String value) {
    switch (value) {
      case 'mismo_dia':
        return 'Mismo día';
      case 'centro':
        return 'Centro';
      case 'residencial':
        return 'Residencial';
      case 'periferia':
        return 'Periferia';
      case 'rural':
        return 'Rural';
      case 'bajo':
        return 'Bajo';
      case 'medio':
        return 'Medio';
      case 'alto':
        return 'Alto';
      case 'normal':
        return 'Normal';
      case 'express':
        return 'Express';
      case 'auto':
        return 'Auto';
      case 'despejado':
        return 'Despejado';
      case 'lluvia':
        return 'Lluvia';
      case 'viento_fuerte':
        return 'Viento fuerte';
      case 'arbol':
        return 'Árbol';
      case 'bosque':
        return 'Bosque';
      case 'red':
        return 'Red';
      case 'ors':
        return 'ORS';
      case 'dijkstra':
        return 'Dijkstra';
      default:
        final hora = int.tryParse(value);
        return hora != null ? '${hora.toString().padLeft(2, '0')}:00' : value;
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    return PopScope(
      canPop: !_submitting,
      child: Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: SizedBox(
          width: math.min(screenSize.width - 32, 760),
          height: math.min(screenSize.height - 32, 900),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 10),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Nuevo pedido',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: const Color(0xFF171D3C),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Form(
                  key: _formKey,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final formWidth = constraints.maxWidth - 48;
                      final pairWidth = formWidth < 480
                          ? formWidth
                          : (formWidth - 16) / 2;
                      final tripleWidth = formWidth < 480
                          ? (formWidth - 12) / 2
                          : (formWidth - 32) / 3;
                      return ListView(
                        padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
                        children: [
                          const Text(
                            'Datos del paquete',
                            style: TextStyle(
                              color: Color(0xFF20284A),
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 16,
                            runSpacing: 12,
                            children: [
                              SizedBox(
                                width: pairWidth,
                                child: _numberField(
                                  label: 'Peso (kg)',
                                  controller: _peso,
                                  maximum: 1000,
                                ),
                              ),
                              SizedBox(
                                width: pairWidth,
                                child: _numberField(
                                  label: 'Valor declarado (MXN)',
                                  controller: _valorDeclarado,
                                  maximum: 10000000,
                                  allowZero: true,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 14,
                            runSpacing: 12,
                            children: [
                              SizedBox(
                                width: tripleWidth,
                                child: _numberField(
                                  label: 'Largo (cm)',
                                  controller: _largo,
                                  maximum: 500,
                                ),
                              ),
                              SizedBox(
                                width: tripleWidth,
                                child: _numberField(
                                  label: 'Ancho (cm)',
                                  controller: _ancho,
                                  maximum: 500,
                                ),
                              ),
                              SizedBox(
                                width: tripleWidth,
                                child: _numberField(
                                  label: 'Alto (cm)',
                                  controller: _alto,
                                  maximum: 500,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Hora de salida: se usará la hora local del sistema al crear el pedido.',
                            style: const TextStyle(
                              color: Color(0xFF20284A),
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 18,
                            runSpacing: 4,
                            children: [
                              _flagCheckbox(
                                'Frágil',
                                _fragil,
                                (value) => setState(() => _fragil = value),
                              ),
                              _flagCheckbox(
                                'Refrigerado',
                                _refrigerado,
                                (value) => setState(() => _refrigerado = value),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 14,
                            runSpacing: 10,
                            children: [
                              SizedBox(
                                width: tripleWidth,
                                child: _dropdownField(
                                  label: 'Prioridad',
                                  value: _prioridad,
                                  options: _prioridades,
                                  onChanged: (value) => setState(
                                    () => _prioridad = value ?? 'normal',
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: tripleWidth,
                                child: _dropdownField(
                                  label: 'Zona destino',
                                  value: _zonaDestino,
                                  options: _zonas,
                                  onChanged: (value) => setState(
                                    () => _zonaDestino = value ?? 'centro',
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: tripleWidth,
                                child: _dropdownField(
                                  label: 'Tráfico',
                                  value: _trafico,
                                  options: _traficos,
                                  onChanged: (value) => setState(
                                    () => _trafico = value ?? 'medio',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 14,
                            runSpacing: 10,
                            children: [
                              SizedBox(
                                width: tripleWidth,
                                child: _dropdownField(
                                  label: 'Clima',
                                  value: _clima,
                                  options: _climas,
                                  onChanged: (value) =>
                                      setState(() => _clima = value ?? 'auto'),
                                ),
                              ),
                              SizedBox(
                                width: tripleWidth,
                                child: _dropdownField(
                                  label: 'Modelo',
                                  value: _modelo,
                                  options: _modelos,
                                  onChanged: (value) => setState(
                                    () => _modelo = value ?? 'arbol',
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: tripleWidth,
                                child: _dropdownField(
                                  label: 'Motor',
                                  value: _motor,
                                  options: _motores,
                                  onChanged: (value) =>
                                      setState(() => _motor = value ?? 'ors'),
                                ),
                              ),
                              SizedBox(
                                width: tripleWidth,
                                child: _dropdownField(
                                  label: 'Hora de salida',
                                  value: _horaSalida,
                                  options: _horas,
                                  onChanged: (value) => setState(
                                    () => _horaSalida =
                                        value ?? '${DateTime.now().hour}',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          const Text(
                            'Selecciona el destino en el mapa',
                            style: TextStyle(
                              color: Color(0xFF20284A),
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Haz clic en el mapa para colocar el marcador; '
                            'puedes arrastrarlo para ajustar la ubicación.',
                            style: TextStyle(
                              color: Color(0xFF20284A),
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: SizedBox(
                              height: 292,
                              child: LeafletDestinationPicker(
                                initialCenter: _mapCenter,
                                onSelected: (destination) {
                                  setState(() {
                                    _destino = destination;
                                    _error = null;
                                  });
                                },
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _destino == null
                                ? 'Destino aún no seleccionado'
                                : 'Destino: ${_destino!.latitude.toStringAsFixed(6)}, '
                                      '${_destino!.longitude.toStringAsFixed(6)}',
                            style: TextStyle(
                              color: _destino == null
                                  ? const Color(0xFF687494)
                                  : const Color(0xFF087A50),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFE3DF),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                _error!,
                                style: const TextStyle(
                                  color: Color(0xFFC63827),
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 24, 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: _submitting
                          ? null
                          : () => Navigator.of(context).pop(),
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFF20284A),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 15,
                        ),
                        side: const BorderSide(color: Color(0xFFDCE3F2)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Cancelar'),
                    ),
                    const SizedBox(width: 12),
                    FilledButton.icon(
                      onPressed: _submitting ? null : _submit,
                      icon: _submitting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.add),
                      label: Text(
                        _submitting ? 'Creando pedido...' : 'Crear pedido',
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: AdminLayout.blue,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 15,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
