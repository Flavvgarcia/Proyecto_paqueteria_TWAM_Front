import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/tema.dart';
import '../../data/auth/service/auth_service.dart';
import '../../data/pedidos/models/pedido_detalle.dart';
import '../../data/pedidos/service/pedido_service.dart';
import '../../widgets/comunes/chip_fuente.dart';
import '../../widgets/comunes/linea_estado.dart';
import '../../widgets/comunes/tarjeta_decision.dart';
import '../../widgets/leaflet_map.dart';
import '../../widgets/repartidor_top_bar.dart';

/// Seguimiento de un pedido para el cliente: la versión corta del detalle del admin.
/// Arriba dónde va y cuándo llega; luego el mapa, por qué va en ese medio (en una frase)
/// y cuánto cuesta. Sin la traza técnica: eso es del panel del admin.
class SeguimientoScreen extends StatefulWidget {
  const SeguimientoScreen({required this.folio, super.key});

  final String folio;

  @override
  State<SeguimientoScreen> createState() => _SeguimientoScreenState();
}

class _SeguimientoScreenState extends State<SeguimientoScreen> {
  final _service = PedidoService();
  late Future<PedidoDetalle> _futuro;
  bool _cancelando = false;

  @override
  void initState() {
    super.initState();
    _futuro = _service.obtenerDetalle(widget.folio);
  }

  void _recargar() => setState(() => _futuro = _service.obtenerDetalle(widget.folio));

  Future<void> _cancelar(String folio) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancelar pedido'),
        content: Text('¿Cancelar el pedido $folio? Todavía no sale.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Volver')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Tema.mal),
            child: const Text('Cancelar pedido'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _cancelando = true);
    try {
      await _service.actualizarEstado(folio, 'cancelado');
      _recargar();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensajeDeError(e))));
      }
    } finally {
      if (mounted) setState(() => _cancelando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Tema.fondo,
      body: Column(
        children: [
          const RepartidorTopBar(),
          Expanded(
            child: FutureBuilder<PedidoDetalle>(
              future: _futuro,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(mensajeDeError(snapshot.error!), textAlign: TextAlign.center),
                        const SizedBox(height: 8),
                        TextButton(onPressed: _recargar, child: const Text('Reintentar')),
                      ],
                    ),
                  );
                }
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final p = snapshot.data!;
                return RefreshIndicator(
                  onRefresh: () async => _recargar(),
                  child: ListView(
                    padding: const EdgeInsets.all(18),
                    children: [
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 720),
                          child: _Contenido(
                            pedido: p,
                            cancelando: _cancelando,
                            onCancelar: p.siguientes.contains('cancelado') && p.estado == 'registrado'
                                ? () => _cancelar(p.folio)
                                : null,
                          ),
                        ),
                      ),
                    ],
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

class _Contenido extends StatelessWidget {
  const _Contenido({required this.pedido, required this.cancelando, required this.onCancelar});

  final PedidoDetalle pedido;
  final bool cancelando;
  final VoidCallback? onCancelar;

  @override
  Widget build(BuildContext context) {
    final plan = pedido.plan;
    final parada = pedido.parada;
    final tarifa = pedido.tarifa;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => context.go('/mis-pedidos'),
            icon: const Icon(Icons.arrow_back, size: 16),
            label: const Text('Mis pedidos'),
          ),
        ),
        Text('Pedido ${pedido.folio}', style: Tema.titulo),
        const SizedBox(height: 4),
        Text(_frasePrincipal(pedido), style: const TextStyle(color: Tema.textoMedio, fontSize: 15)),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: Tema.cajaTarjeta(),
          child: LineaDeEstado(estado: pedido.estado, historial: pedido.historial),
        ),
        if (pedido.paquete != null) ...[
          const SizedBox(height: 14),
          _TuPaquete(paquete: pedido.paquete!),
        ],
        const SizedBox(height: 14),
        if (plan != null && plan.tieneRuta)
          ClipRRect(
            borderRadius: BorderRadius.circular(Tema.radio),
            child: SizedBox(
              height: 260,
              child: LeafletMap(origin: plan.origen!, destination: plan.destino!, route: plan.trazo),
            ),
          ),
        const SizedBox(height: 14),
        TarjetaDecision(
          titulo: 'Por qué va en ${nombreMedio(pedido.medio).toLowerCase()}',
          icono: iconoMedio(pedido.medio),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_porQue(pedido), style: const TextStyle(color: Tema.texto, fontSize: 14, height: 1.4)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (plan?.fuente != null) ChipFuente(plan!.fuente, prefijo: 'ruta con'),
                  if (pedido.climaInfo != null) ChipFuente(pedido.climaInfo!.fuente, prefijo: 'clima de'),
                ],
              ),
            ],
          ),
        ),
        if (parada != null && parada.total > 1) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: Tema.cajaTarjeta(),
            child: Row(
              children: [
                const Icon(Icons.alt_route, color: Tema.azul),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Tu paquete comparte viaje: es la parada ${parada.orden} de ${parada.total} '
                    'de su vehículo. Así sale más barato y contamina menos.',
                    style: Tema.cuerpo,
                  ),
                ),
              ],
            ),
          ),
        ],
        if (tarifa?.total != null) ...[
          const SizedBox(height: 14),
          TarjetaDecision(
            titulo: 'Lo que pagas',
            icono: Icons.payments_outlined,
            cifra: '\$${formatoNumero(tarifa!.total!)} ${tarifa.moneda.isEmpty ? 'MXN' : tarifa.moneda}',
            child: Column(
              children: [
                for (final c in tarifa.conceptos)
                  FilaDato(c.concepto, c.monto == null ? '—' : '\$${c.monto!.toStringAsFixed(2)}'),
                if (tarifa.seguro != null) FilaDato('Seguro', '\$${tarifa.seguro!.toStringAsFixed(2)}'),
              ],
            ),
          ),
        ],
        if (onCancelar != null) ...[
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: cancelando ? null : onCancelar,
            icon: const Icon(Icons.close),
            label: Text(cancelando ? 'Cancelando…' : 'Cancelar pedido'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Tema.mal,
              side: const BorderSide(color: Tema.mal),
              minimumSize: const Size.fromHeight(48),
            ),
          ),
        ],
      ],
    );
  }

  static String _frasePrincipal(PedidoDetalle p) {
    final parada = p.parada;
    return switch (p.estado) {
      'entregado' => 'Entregado. ¡Gracias por usar Llevo!',
      'cancelado' => 'Este pedido se canceló.',
      'en_camino' when parada?.minAcumulado != null =>
        'Va en camino: llega en unos ${formatoNumero(parada!.minAcumulado!)} min.',
      'en_camino' => 'Va en camino.',
      'registrado' when p.esperaVehiculo && p.enEspera != null =>
        'Esperando vehículo: vas ${p.enEspera!.posicion}.º en la fila. Sale en cuanto se libere uno.',
      'registrado' when p.esperaVehiculo =>
        'Esperando vehículo: sale en cuanto se libere uno.',
      _ => 'Registrado: sale cuando el repartidor inicie su ruta.',
    };
  }

  /// Por qué ese medio, en una frase sin tecnicismos.
  static String _porQue(PedidoDetalle p) {
    final d = p.decision;
    final medio = nombreMedio(p.medio).toLowerCase();
    final km = p.distanciaKm == null ? null : formatoNumero(p.distanciaKm!);
    if (d == null) return p.motivo.isEmpty ? 'Se eligió $medio para tu envío.' : p.motivo;
    if (d.planB) {
      return 'En ese momento no pudimos consultar al sistema que elige el vehículo, '
          'así que va en $medio, el medio de respaldo.';
    }
    final preferido = d.preferido;
    if (d.corregidoPorReglas && preferido != null) {
      return 'El sistema pensó primero en ${nombreMedio(preferido).toLowerCase()}, pero no '
          'cumple las reglas para tu paquete (peso, tamaño, distancia o clima), así que va en $medio.';
    }
    if (preferido != null && preferido != p.medio) {
      return 'Lo ideal era ${nombreMedio(preferido).toLowerCase()}, pero no había uno libre: '
          'va en $medio.';
    }
    final confianza = d.ranking.where((o) => o.medio == p.medio).map((o) => o.confianza).firstOrNull;
    return 'Para ${km == null ? 'esta distancia' : '$km km'}'
        '${p.clima.isEmpty ? '' : ' con clima ${p.clima.replaceAll('_', ' ')}'}, '
        '$medio es la mejor opción'
        '${confianza == null ? '' : ' (el sistema estaba ${(confianza * 100).round()}% seguro)'}.';
  }
}

class _TuPaquete extends StatelessWidget {
  const _TuPaquete({required this.paquete});

  final PaquetePedido paquete;

  @override
  Widget build(BuildContext context) {
    final p = paquete;
    final partes = [
      if (p.pesoKg != null) '${formatoNumero(p.pesoKg!, decimales: 2)} kg',
      if (p.tieneMedidas)
        '${formatoNumero(p.largoCm!)} × ${formatoNumero(p.anchoCm!)} × ${formatoNumero(p.altoCm!)} cm',
      if (p.fragil) 'frágil',
      if (p.refrigerado) 'refrigerado',
      'prioridad ${nombrePrioridad(p.prioridad).toLowerCase()}',
    ];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: Tema.cajaTarjeta(),
      child: Row(
        children: [
          const Icon(Icons.inventory_2_outlined, color: Tema.azul),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Tu paquete', style: Tema.etiqueta),
                Text(partes.join(' · '),
                    style: const TextStyle(color: Tema.texto, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
