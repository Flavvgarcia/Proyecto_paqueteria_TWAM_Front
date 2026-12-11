import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/sesion.dart';
import '../../core/tema.dart';
import '../../data/auth/service/auth_service.dart';
import '../../data/pedidos/models/pedido.dart';
import '../../data/pedidos/service/pedido_service.dart';
import '../../widgets/admin_layout.dart';
import '../../widgets/repartidor_top_bar.dart';
import '../admin/envios_screen.dart' show mostrarNuevoPedido;

/// Vista del cliente: sus pedidos (GET /mis-pedidos), crear uno nuevo y cancelar los que
/// todavía no salen. El backend solo le regresa SUS pedidos y solo le deja cancelar esos.
class MisPedidosScreen extends StatefulWidget {
  const MisPedidosScreen({super.key});

  @override
  State<MisPedidosScreen> createState() => _MisPedidosScreenState();
}

class _MisPedidosScreenState extends State<MisPedidosScreen> {
  final PedidoService _service = PedidoService();
  List<Pedido> _pedidos = const [];
  bool _loading = true;
  String? _error;
  String? _cancelando;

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
      final pedidos = await _service.misPedidos();
      if (mounted) setState(() => _pedidos = pedidos);
    } catch (error) {
      if (mounted) setState(() => _error = mensajeDeError(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Crea el envío y abre su seguimiento.
  Future<void> _nuevo() async {
    final folio = await mostrarNuevoPedido(context, _service);
    if (folio == null || !mounted) return;
    if (folio.isEmpty) {
      await _cargar();
      return;
    }
    context.go('/seguimiento/$folio');
  }

  Future<void> _cancelar(Pedido pedido) async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancelar pedido'),
        content: Text('¿Cancelar el pedido ${pedido.folio}?'),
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
    if (confirmado != true || !mounted) return;
    setState(() => _cancelando = pedido.folio);
    try {
      await _service.actualizarEstado(pedido.folio, 'cancelado');
      await _cargar();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(mensajeDeError(error))));
    } finally {
      if (mounted) setState(() => _cancelando = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminLayout.canvas,
      body: Column(
        children: [
          const RepartidorTopBar(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _cargar,
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 820),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Mis pedidos',
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineMedium
                                        ?.copyWith(
                                          color: const Color(0xFF171D3C),
                                          fontWeight: FontWeight.w800,
                                        ),
                                  ),
                                  Text(
                                    'Hola, ${Sesion.usuario?.nombre ?? ''}',
                                    style: const TextStyle(
                                      color: Color(0xFF687494),
                                    ),
                                  ),
                                ],
                              ),
                              FilledButton.icon(
                                onPressed: _loading ? null : _nuevo,
                                icon: const Icon(Icons.add),
                                label: const Text('Nuevo envío'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: AdminLayout.blue,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          if (_loading && _pedidos.isEmpty)
                            const Padding(
                              padding: EdgeInsets.all(48),
                              child: Center(child: CircularProgressIndicator()),
                            )
                          else if (_error != null)
                            _Aviso(texto: _error!, onRetry: _cargar)
                          else if (_pedidos.isEmpty)
                            _Bienvenida(onNuevo: _nuevo)
                          else
                            for (final pedido in _pedidos)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(16),
                                  onTap: () => context.go('/seguimiento/${pedido.folio}'),
                                  child: _PedidoCard(
                                  pedido: pedido,
                                  cancelando: _cancelando == pedido.folio,
                                  onCancelar: pedido.siguientes.contains(
                                            'cancelado',
                                          ) &&
                                          pedido.estado == 'registrado'
                                      ? () => _cancelar(pedido)
                                      : null,
                                  ),
                                ),
                              ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PedidoCard extends StatelessWidget {
  const _PedidoCard({
    required this.pedido,
    required this.cancelando,
    required this.onCancelar,
  });

  final Pedido pedido;
  final bool cancelando;
  final VoidCallback? onCancelar;

  @override
  Widget build(BuildContext context) {
    final total = pedido.total;
    final fuente = switch (pedido.fuenteRuta) {
      'dijkstra' => 'Ruta calculada con Dijkstra',
      'openrouteservice' => 'Ruta calculada con ORS',
      'linea_recta' => 'Vuelo en línea recta (dron)',
      'estimado' => 'Distancia estimada',
      _ => null,
    };
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE1E6F2)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                pedido.folio,
                style: const TextStyle(
                  color: Color(0xFF20284A),
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 10),
              _Estado(estado: pedido.estado),
              const Spacer(),
              if (total != null)
                Text(
                  '\$${total.toStringAsFixed(0)} MXN',
                  style: const TextStyle(
                    color: Color(0xFF20284A),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              const Icon(Icons.chevron_right, color: Color(0xFF687494)),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            [
              'Se envía en ${pedido.medio}',
              if (pedido.vehiculo != null) 'vehículo ${pedido.vehiculo}',
              if (pedido.distanciaKm != null)
                '${pedido.distanciaKm!.toStringAsFixed(1)} km',
            ].join(' · '),
            style: const TextStyle(color: Color(0xFF526080), fontSize: 13),
          ),
          if (fuente != null) ...[
            const SizedBox(height: 4),
            Text(
              fuente,
              style: const TextStyle(color: Color(0xFF687494), fontSize: 12),
            ),
          ],
          if (onCancelar != null) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: cancelando ? null : onCancelar,
              icon: const Icon(Icons.close, size: 18),
              label: Text(cancelando ? 'Cancelando…' : 'Cancelar pedido'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFC63827),
                side: const BorderSide(color: Color(0xFFC63827)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Estado extends StatelessWidget {
  const _Estado({required this.estado});

  final String estado;

  @override
  Widget build(BuildContext context) {
    final (texto, fondo, color) = switch (estado) {
      'en_camino' => (
        'En camino',
        const Color(0xFFE9EDFF),
        const Color(0xFF2857B2),
      ),
      'entregado' => (
        'Entregado',
        const Color(0xFFDDF5EB),
        const Color(0xFF087A50),
      ),
      'cancelado' => (
        'Cancelado',
        const Color(0xFFFFE3DF),
        const Color(0xFFC63827),
      ),
      _ => ('Registrado', const Color(0xFFFFEBD6), const Color(0xFF9B5100)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        texto,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _Aviso extends StatelessWidget {
  const _Aviso({required this.texto, this.onRetry});

  final String texto;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE1E6F2)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            texto,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF526080)),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 12),
            TextButton(onPressed: onRetry, child: const Text('Reintentar')),
          ],
        ],
      ),
    );
  }
}

/// Lo que ve un cliente nuevo: cómo funciona Llevo en cuatro pasos y un botón para empezar.
class _Bienvenida extends StatelessWidget {
  const _Bienvenida({required this.onNuevo});

  final VoidCallback onNuevo;

  static const _pasos = [
    (Icons.add_box_outlined, 'Crea tu envío', 'Dinos qué mandas y marca en el mapa a dónde va.'),
    (Icons.alt_route, 'Calculamos todo', 'Elegimos el vehículo, la ruta más corta y revisamos el clima.'),
    (Icons.local_shipping_outlined, 'Lo llevamos', 'Sigue tu paquete paso a paso hasta su destino.'),
    (Icons.receipt_long_outlined, 'Pagas lo justo', 'Ves la tarifa desglosada antes de que salga.'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Tema.marino, Tema.azul],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(Tema.radio + 4),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Bienvenido a Llevo',
                style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              const Text(
                'Mandar un paquete en Morelia, sin complicarte.',
                style: TextStyle(color: Color(0xFFDCE5F2), fontSize: 15),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: onNuevo,
                icon: const Icon(Icons.add),
                label: const Text('Crear mi primer envío'),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Tema.azul,
                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        LayoutBuilder(
          builder: (context, constraints) {
            final columnas = constraints.maxWidth >= 680 ? 4 : 2;
            final ancho = (constraints.maxWidth - 12 * (columnas - 1)) / columnas;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (var i = 0; i < _pasos.length; i++)
                  SizedBox(
                    width: ancho,
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: Tema.cajaTarjeta(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 18,
                                backgroundColor: Tema.infoFondo,
                                child: Icon(_pasos[i].$1, size: 18, color: Tema.azul),
                              ),
                              const Spacer(),
                              Text('${i + 1}', style: const TextStyle(color: Tema.borde, fontSize: 28, fontWeight: FontWeight.w900)),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(_pasos[i].$2, style: Tema.tituloTarjeta),
                          const SizedBox(height: 4),
                          Text(_pasos[i].$3, style: Tema.cuerpo),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
