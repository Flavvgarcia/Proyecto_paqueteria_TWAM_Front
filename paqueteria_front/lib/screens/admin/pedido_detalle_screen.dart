import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/sesion.dart';
import '../../core/tema.dart';
import '../../data/auth/service/auth_service.dart';
import '../../data/pedidos/models/pedido_detalle.dart';
import '../../data/pedidos/service/pedido_service.dart';
import '../../widgets/admin_layout.dart';
import '../../widgets/comunes/chip_fuente.dart';
import '../../widgets/comunes/linea_estado.dart';
import '../../widgets/comunes/tarjeta_decision.dart';
import '../../widgets/comunes/traza_panel.dart';
import '../../widgets/leaflet_map.dart';

/// Detalle de un pedido en tres capas:
///   1. Estado: qué pasó y qué sigue (línea de tiempo + botones de `siguientes`).
///   2. Decisión: por qué así (medio, ruta, clima y tarifa, cada uno con su fuente).
///   3. Traza: cómo lo calculó el backend, paso por paso (plegado).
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

  /// Cambia el estado con `PATCH /pedidos/<folio>` (con la sesión del admin) y recarga.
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
            style: FilledButton.styleFrom(backgroundColor: _accionColor(nuevo)),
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
        SnackBar(content: Text('Pedido $folio: ${_estadoLabel(nuevo)}')),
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

  /// Pide a la flota un vehículo ya para un pedido de la cola (POST /pedidos/<folio>/asignar).
  Future<void> _asignar(String folio) async {
    setState(() => _cambiando = true);
    try {
      await _service.asignarVehiculo(folio);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Pedido $folio: vehículo asignado')),
      );
      _reintentar();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensajeDeError(error))));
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
          final detalle = snapshot.data!;
          return _DetalleContent(
            detalle: detalle,
            cambiando: _cambiando,
            onCambiarEstado: (nuevo) => _cambiarEstado(detalle.folio, nuevo),
            onAsignar: () => _asignar(detalle.folio),
          );
        },
      ),
    );
  }

  String _errorMessage(Object error) {
    if (error is DioException && error.response?.statusCode == 404) {
      return 'No existe el pedido ${widget.folio}.';
    }
    if (error is DioException && error.response?.statusCode != null) {
      return 'No se pudo cargar el pedido ${widget.folio} '
          '(HTTP ${error.response!.statusCode}).';
    }
    return mensajeDeError(error);
  }
}

class _DetalleContent extends StatelessWidget {
  const _DetalleContent({
    required this.detalle,
    required this.cambiando,
    required this.onCambiarEstado,
    required this.onAsignar,
  });

  final PedidoDetalle detalle;
  final bool cambiando;
  final ValueChanged<String> onCambiarEstado;
  final VoidCallback onAsignar;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compacto = constraints.maxWidth < 760;
        final relleno = compacto ? 16.0 : 28.0;
        final ancho = constraints.maxWidth - relleno * 2;
        // Las cuatro tarjetas de decisión: 2 columnas en pantallas anchas, 1 en angostas.
        final columnas = ancho >= 900 ? 2 : 1;
        final anchoTarjeta = (ancho - Tema.espacio * (columnas - 1)) / columnas;

        return SingleChildScrollView(
          padding: EdgeInsets.all(relleno),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextButton.icon(
                onPressed: () => context.go('/envios'),
                icon: const Icon(Icons.arrow_back, size: 16),
                label: const Text('Volver a envíos'),
                style: TextButton.styleFrom(
                  foregroundColor: Tema.textoMedio,
                  padding: EdgeInsets.zero,
                ),
              ),
              const SizedBox(height: 6),
              _Encabezado(
                detalle: detalle,
                cambiando: cambiando,
                onCambiarEstado: onCambiarEstado,
                onAsignar: onAsignar,
              ),
              const SizedBox(height: 18),

              // ── Capa 1: estado y qué se manda ─────────────────────────────────
              if (columnas == 2)
                // Sin IntrinsicHeight: la línea de estado usa LayoutBuilder, que no lo soporta.
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 3, child: _BandaEstado(detalle: detalle)),
                    const SizedBox(width: Tema.espacio),
                    Expanded(flex: 2, child: _TarjetaPaquete(paquete: detalle.paquete)),
                  ],
                )
              else ...[
                _BandaEstado(detalle: detalle),
                const SizedBox(height: Tema.espacio),
                _TarjetaPaquete(paquete: detalle.paquete),
              ],
              const SizedBox(height: 22),

              // ── Capa 2: decisión ──────────────────────────────────────────────
              const _TituloCapa(
                titulo: 'Por qué así',
                detalle: 'Cada dato dice qué servicio lo calculó y con qué.',
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: Tema.espacio,
                runSpacing: Tema.espacio,
                children: [
                  SizedBox(width: anchoTarjeta, child: _TarjetaMedio(detalle: detalle)),
                  SizedBox(width: anchoTarjeta, child: _TarjetaRuta(detalle: detalle)),
                  SizedBox(width: anchoTarjeta, child: _TarjetaClima(detalle: detalle)),
                  SizedBox(width: anchoTarjeta, child: _TarjetaTarifa(detalle: detalle)),
                ],
              ),
              const SizedBox(height: 22),

              // ── Capa 3: traza ─────────────────────────────────────────────────
              TrazaPanel(pasos: detalle.traza, peticion: detalle.peticion),
            ],
          ),
        );
      },
    );
  }
}

class _Encabezado extends StatelessWidget {
  const _Encabezado({
    required this.detalle,
    required this.cambiando,
    required this.onCambiarEstado,
    required this.onAsignar,
  });

  final PedidoDetalle detalle;
  final bool cambiando;
  final ValueChanged<String> onCambiarEstado;
  final VoidCallback onAsignar;

  @override
  Widget build(BuildContext context) {
    // «En camino» lo marca el repartidor cuando sale (el backend se lo niega al admin):
    // aquí el admin solo ve cancelar / marcar entregado, y «Asignar vehículo» si está en cola.
    final acciones = [
      for (final e in detalle.siguientes)
        if (e != 'en_camino' || Sesion.usuario?.esAdmin != true) e,
    ];
    return Wrap(
      spacing: 16,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      alignment: WrapAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('Envío ${detalle.folio}', style: Tema.titulo),
                _EstadoBadge(estado: detalle.estado),
                if (detalle.planB) ...[
                  const Tooltip(
                    message:
                        'No se pudo consultar al modelo: el pedido se creó con el medio por defecto.',
                    child: _Etiqueta(texto: 'Plan B', color: Tema.aviso, fondo: Tema.avisoFondo),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Registrado el ${detalle.creadoEn.isEmpty ? '—' : detalle.creadoEn}',
              style: Tema.cuerpo,
            ),
          ],
        ),
        if (acciones.isNotEmpty || detalle.esperaVehiculo)
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              if (detalle.esperaVehiculo)
                FilledButton.icon(
                  onPressed: cambiando ? null : onAsignar,
                  icon: const Icon(Icons.local_shipping_outlined, size: 18),
                  label: const Text('Asignar vehículo'),
                ),
              for (final estado in acciones)
                estado == 'cancelado'
                    ? OutlinedButton.icon(
                        onPressed: cambiando ? null : () => onCambiarEstado(estado),
                        icon: Icon(_accionIcon(estado), size: 18),
                        label: Text(_accionLabel(estado)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Tema.mal,
                          side: const BorderSide(color: Tema.mal),
                        ),
                      )
                    : FilledButton.icon(
                        onPressed: cambiando ? null : () => onCambiarEstado(estado),
                        icon: cambiando
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Icon(_accionIcon(estado), size: 18),
                        label: Text(_accionLabel(estado)),
                        style: FilledButton.styleFrom(
                          backgroundColor: _accionColor(estado),
                        ),
                      ),
            ],
          ),
      ],
    );
  }
}

class _BandaEstado extends StatelessWidget {
  const _BandaEstado({required this.detalle});

  final PedidoDetalle detalle;

  @override
  Widget build(BuildContext context) {
    final parada = detalle.parada;
    final vehiculo = detalle.vehiculo;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: Tema.cajaTarjeta(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LineaDeEstado(estado: detalle.estado, historial: detalle.historial),
          if (detalle.esperaVehiculo) ...[
            const SizedBox(height: 16),
            _AvisoCola(lugar: detalle.enEspera, medio: detalle.medio),
          ],
          const Divider(height: 32),
          Wrap(
            spacing: 28,
            runSpacing: 12,
            children: [
              _DatoCorto(
                icono: iconoMedio(detalle.medio),
                etiqueta: 'Vehículo',
                valor: vehiculo == null
                    ? 'En espera de ${nombreMedio(detalle.medio).toLowerCase()}'
                    : '$vehiculo · ${nombreMedio(detalle.medio)}',
              ),
              if (parada != null && parada.total > 0)
                _DatoCorto(
                  icono: Icons.alt_route,
                  etiqueta: 'Recorrido del vehículo',
                  valor: 'Parada ${parada.orden} de ${parada.total}',
                  ayuda:
                      'Flota junta pedidos que van a la misma zona y ordena las paradas con 2-opt '
                      '(el orden puede cambiar si se suma otro pedido).',
                ),
              if (parada?.minAcumulado != null)
                _DatoCorto(
                  icono: Icons.schedule,
                  etiqueta: 'Llega en',
                  valor:
                      '~${formatoNumero(parada!.minAcumulado!)} min desde que sale'
                      '${parada.kmAcumulado == null ? '' : ' (${formatoNumero(parada.kmAcumulado!)} km)'}',
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// "En espera de vehículo": su lugar en la cola y qué va a pasar.
class _AvisoCola extends StatelessWidget {
  const _AvisoCola({required this.lugar, required this.medio});

  final LugarEnCola? lugar;
  final String medio;

  @override
  Widget build(BuildContext context) {
    final l = lugar;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Tema.avisoFondo, borderRadius: BorderRadius.circular(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.hourglass_top_rounded, color: Tema.aviso),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l == null
                      ? 'En espera de vehículo'
                      : 'En espera de vehículo · ${l.posicion}.º de ${l.de} en la cola',
                  style: const TextStyle(color: Tema.aviso, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                Text(
                  'No había ${nombreMedio(medio).toLowerCase()} con espacio. Sale solo en cuanto se '
                  'libere uno (primero los express, luego los más antiguos). También puedes '
                  'intentarlo ya con «Asignar vehículo».',
                  style: const TextStyle(color: Tema.aviso, fontSize: 12.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Qué se manda: peso, medidas, valor y las condiciones que usó el modelo para decidir.
class _TarjetaPaquete extends StatelessWidget {
  const _TarjetaPaquete({required this.paquete});

  final PaquetePedido? paquete;

  @override
  Widget build(BuildContext context) {
    final p = paquete;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: Tema.cajaTarjeta(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.inventory_2_outlined, size: 18, color: Tema.azul),
              SizedBox(width: 8),
              Text('El paquete', style: Tema.tituloTarjeta),
            ],
          ),
          const SizedBox(height: 14),
          if (p == null)
            const Text('Este pedido no trae los datos del paquete.', style: Tema.etiqueta)
          else ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (p.fragil)
                  const _Marca(icono: Icons.wine_bar_outlined, texto: 'Frágil', color: Tema.aviso, fondo: Tema.avisoFondo),
                if (p.refrigerado)
                  const _Marca(icono: Icons.ac_unit, texto: 'Refrigerado', color: Tema.azul, fondo: Tema.infoFondo),
                if (!p.fragil && !p.refrigerado)
                  const _Marca(icono: Icons.check, texto: 'Sin cuidados especiales', color: Tema.textoMedio, fondo: Tema.suave),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 22,
              runSpacing: 14,
              children: [
                _DatoPaquete(
                  etiqueta: 'Peso',
                  valor: p.pesoKg == null ? '—' : '${formatoNumero(p.pesoKg!, decimales: 2)} kg',
                ),
                _DatoPaquete(
                  etiqueta: 'Medidas (L × A × H)',
                  valor: p.tieneMedidas
                      ? '${formatoNumero(p.largoCm!)} × ${formatoNumero(p.anchoCm!)} × ${formatoNumero(p.altoCm!)} cm'
                      : '—',
                ),
                if (p.volumenL != null)
                  _DatoPaquete(etiqueta: 'Volumen', valor: '${formatoNumero(p.volumenL!, decimales: 2)} L'),
                if (p.valorDeclaradoMxn != null)
                  _DatoPaquete(etiqueta: 'Valor declarado', valor: '\$${formatoNumero(p.valorDeclaradoMxn!)} MXN'),
                _DatoPaquete(etiqueta: 'Prioridad', valor: nombrePrioridad(p.prioridad)),
                _DatoPaquete(etiqueta: 'Zona de destino', valor: nombreZona(p.zonaDestino)),
                _DatoPaquete(etiqueta: 'Tráfico', valor: nombreTrafico(p.trafico)),
                if (p.horaSalida != null)
                  _DatoPaquete(etiqueta: 'Hora de salida', valor: '${p.horaSalida.toString().padLeft(2, '0')}:00'),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _DatoPaquete extends StatelessWidget {
  const _DatoPaquete({required this.etiqueta, required this.valor});

  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(etiqueta, style: Tema.etiqueta),
        const SizedBox(height: 2),
        Text(valor, style: const TextStyle(color: Tema.texto, fontWeight: FontWeight.w700)),
      ],
    );
  }
}

class _Marca extends StatelessWidget {
  const _Marca({required this.icono, required this.texto, required this.color, required this.fondo});

  final IconData icono;
  final String texto;
  final Color color;
  final Color fondo;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 14, color: color),
          const SizedBox(width: 5),
          Text(texto, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

// ── Tarjetas de decisión ────────────────────────────────────────────────────────

class _TarjetaMedio extends StatelessWidget {
  const _TarjetaMedio({required this.detalle});

  final PedidoDetalle detalle;

  @override
  Widget build(BuildContext context) {
    final decision = detalle.decision;
    final descartados = decision?.descartados ?? const <String>[];
    final sinVehiculo =
        decision?.preferido != null &&
        decision!.preferido != detalle.medio &&
        !descartados.contains(decision.preferido);

    return TarjetaDecision(
      titulo: 'Medio de entrega',
      icono: iconoMedio(detalle.medio),
      fuente: decision == null || decision.modelo.isEmpty
          ? null
          : _Etiqueta(
              texto: _nombreModelo(decision.modelo),
              color: Tema.azul,
              fondo: Tema.infoFondo,
            ),
      cifra: nombreMedio(detalle.medio),
      subtitulo: detalle.motivo.isEmpty ? null : detalle.motivo,
      aviso: decision?.planB == true
          ? 'Plan B: ${decision!.razon ?? 'no se consultó al modelo'}. Se asignó el medio por defecto.'
          : null,
      child: decision == null || decision.ranking.isEmpty
          ? Text(
              decision == null
                  ? 'Pedido anterior a que se guardara la decisión del modelo.'
                  : 'Sin ranking del modelo.',
              style: Tema.etiqueta,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Qué tan seguro estaba el modelo de cada medio', style: Tema.etiqueta),
                const SizedBox(height: 8),
                for (final opcion in decision.ranking)
                  _BarraConfianza(
                    opcion: opcion,
                    elegido: opcion.medio == detalle.medio,
                    descartado: descartados.contains(opcion.medio),
                    sinVehiculo: sinVehiculo && opcion.medio == decision.preferido,
                  ),
                if (descartados.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Las reglas del negocio descartan lo imposible aunque el modelo lo prefiera: '
                    'peso, volumen y distancia máximos, refrigerado solo en camioneta, '
                    'y el dron solo con cielo despejado, de día y fuera del centro.',
                    style: Tema.etiqueta,
                  ),
                ],
              ],
            ),
    );
  }

  static String _nombreModelo(String modelo) => switch (modelo) {
    'arbol' => 'Árbol de decisión',
    'bosque' => 'Random forest',
    'red' => 'Red neuronal',
    _ => modelo,
  };
}

class _BarraConfianza extends StatelessWidget {
  const _BarraConfianza({
    required this.opcion,
    required this.elegido,
    required this.descartado,
    required this.sinVehiculo,
  });

  final OpcionMedio opcion;
  final bool elegido;
  final bool descartado;
  final bool sinVehiculo;

  @override
  Widget build(BuildContext context) {
    final color = elegido ? Tema.bien : (descartado ? Tema.mal : Tema.textoSuave);
    final nota = elegido
        ? 'elegido'
        : descartado
        ? 'descartado por reglas'
        : sinVehiculo
        ? 'sin vehículo libre'
        : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(iconoMedio(opcion.medio), size: 16, color: color),
          const SizedBox(width: 6),
          SizedBox(
            width: 82,
            child: Text(
              nombreMedio(opcion.medio),
              style: TextStyle(
                color: Tema.texto,
                fontSize: 12.5,
                fontWeight: elegido ? FontWeight.w800 : FontWeight.w500,
                decoration: descartado ? TextDecoration.lineThrough : null,
              ),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: opcion.confianza.clamp(0.0, 1.0),
                minHeight: 8,
                backgroundColor: Tema.suave,
                color: color,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 38,
            child: Text(
              '${(opcion.confianza * 100).round()}%',
              textAlign: TextAlign.right,
              style: Tema.etiqueta,
            ),
          ),
          SizedBox(
            width: 112,
            child: nota == null
                ? null
                : Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Text(
                      nota,
                      style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _TarjetaRuta extends StatelessWidget {
  const _TarjetaRuta({required this.detalle});

  final PedidoDetalle detalle;

  @override
  Widget build(BuildContext context) {
    final plan = detalle.plan;
    final km = plan?.kilometros;
    final minutos = plan?.minutos;
    return TarjetaDecision(
      titulo: 'Ruta',
      icono: Icons.route,
      fuente: plan == null ? null : ChipFuente(plan.fuente, prefijo: 'con'),
      cifra: km == null
          ? 'Sin plan'
          : '${formatoNumero(km)} km${minutos == null ? '' : ' · ${formatoNumero(minutos)} min'}',
      subtitulo: plan?.indicacion,
      aviso: plan == null
          ? 'Rutas no respondió al crear el pedido: se creó sin plan de entrega.'
          : _avisoMotor(detalle.motorRuta, plan),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              height: 230,
              width: double.infinity,
              child: plan != null && plan.tieneRuta
                  ? LeafletMap(origin: plan.origen!, destination: plan.destino!, route: plan.trazo)
                  : const ColoredBox(
                      color: Tema.suave,
                      child: Center(child: Text('Sin ruta para dibujar', style: Tema.cuerpo)),
                    ),
            ),
          ),
          if (detalle.distanciaKm != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'El modelo eligió el medio con ${formatoNumero(detalle.distanciaKm!)} km por calle',
                    style: Tema.etiqueta,
                  ),
                ),
                ChipFuente(detalle.distanciaFuente),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// Si se pidió un motor y salió otro, se dice (a menos que el backend ya mande su aviso).
  static String? _avisoMotor(String? pedido, PlanPedido plan) {
    if (plan.aviso != null) return plan.aviso;
    final real = plan.fuente;
    if (pedido == null || real == null || real == 'linea_recta') return null;
    final esperado = pedido == 'ors' ? 'openrouteservice' : pedido;
    if (real == esperado || real == pedido) return null;
    return 'Se pidió ${Fuente.de(pedido).etiqueta}, pero la ruta salió con '
        '${Fuente.de(real).etiqueta}.';
  }
}

class _TarjetaClima extends StatelessWidget {
  const _TarjetaClima({required this.detalle});

  final PedidoDetalle detalle;

  @override
  Widget build(BuildContext context) {
    final info = detalle.climaInfo;
    final hora = soloHora(info?.hora);
    final supuesto = info?.fuente == 'supuesto';
    final clima = detalle.clima;
    return TarjetaDecision(
      titulo: 'Clima a la hora de salida',
      icono: _iconoClima(clima),
      fuente: ChipFuente(info?.fuente),
      cifra: clima.isEmpty ? '—' : '${clima[0].toUpperCase()}${clima.substring(1)}',
      subtitulo: hora.isEmpty
          ? (info?.fuente == 'manual' ? 'Escrito a mano al crear el pedido' : null)
          : 'Pronóstico para las $hora',
      aviso: supuesto
          ? '${info?.aviso ?? 'El servicio de clima no respondió'}: '
                'se asumió el clima más prudente.'
          : null,
      child: Column(
        children: [
          if (info?.lluviaMm != null) FilaDato('Lluvia', '${formatoNumero(info!.lluviaMm!)} mm'),
          if (info?.vientoKmh != null) FilaDato('Viento', '${formatoNumero(info!.vientoKmh!)} km/h'),
          if (info?.rafagasKmh != null) FilaDato('Ráfagas', '${formatoNumero(info!.rafagasKmh!)} km/h'),
          if (clima.isNotEmpty && clima != 'despejado' && detalle.medio != 'dron') ...[
            const SizedBox(height: 6),
            const Text(
              'Con este clima el dron queda descartado: solo vuela con cielo despejado.',
              style: Tema.etiqueta,
            ),
          ],
        ],
      ),
    );
  }

  static IconData _iconoClima(String clima) => switch (clima) {
    'despejado' => Icons.wb_sunny_outlined,
    'nublado' => Icons.cloud_outlined,
    'lluvia' => Icons.umbrella_outlined,
    'tormenta' => Icons.thunderstorm_outlined,
    'viento' || 'viento_fuerte' => Icons.air,
    _ => Icons.thermostat,
  };
}

class _TarjetaTarifa extends StatelessWidget {
  const _TarjetaTarifa({required this.detalle});

  final PedidoDetalle detalle;

  @override
  Widget build(BuildContext context) {
    final tarifa = detalle.tarifa;
    final moneda = tarifa?.moneda.isNotEmpty == true ? tarifa!.moneda : 'MXN';
    String dinero(num valor) => '\$${valor.toStringAsFixed(2)}';
    return TarjetaDecision(
      titulo: 'Tarifa',
      icono: Icons.payments_outlined,
      fuente: const _Etiqueta(texto: 'pedidos', color: Tema.azul, fondo: Tema.infoFondo),
      cifra: tarifa?.total == null ? 'Sin tarifa' : '\$${formatoNumero(tarifa!.total!)} $moneda',
      subtitulo: tarifa?.prioridad == null ? null : 'Prioridad: ${_prioridad(tarifa!.prioridad!)}',
      aviso: tarifa == null ? 'Sin distancia no se pudo calcular la tarifa.' : null,
      child: tarifa == null
          ? const SizedBox.shrink()
          : Column(
              children: [
                for (final c in tarifa.conceptos)
                  FilaDato(c.concepto, c.monto == null ? '—' : dinero(c.monto!)),
                if (tarifa.servicio != null) FilaDato('Servicio', dinero(tarifa.servicio!)),
                if (tarifa.multiplicador != null && tarifa.multiplicador != 1)
                  FilaDato('× prioridad', '× ${formatoNumero(tarifa.multiplicador!, decimales: 2)}'),
                if (tarifa.seguro != null) FilaDato('Seguro (sobre el valor declarado)', dinero(tarifa.seguro!)),
                const Divider(height: 16),
                if (tarifa.total != null) FilaDato('Total', '\$${formatoNumero(tarifa.total!)} $moneda', fuerte: true),
              ],
            ),
    );
  }

  static String _prioridad(String p) => switch (p) {
    'mismo_dia' => 'mismo día',
    'express' => 'express',
    'normal' => 'normal',
    _ => p,
  };
}

// ── Piezas pequeñas ────────────────────────────────────────────────────────────

class _TituloCapa extends StatelessWidget {
  const _TituloCapa({required this.titulo, required this.detalle});

  final String titulo;
  final String detalle;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      crossAxisAlignment: WrapCrossAlignment.end,
      children: [
        Text(titulo, style: const TextStyle(color: Tema.texto, fontSize: 18, fontWeight: FontWeight.w800)),
        Text(detalle, style: Tema.cuerpo),
      ],
    );
  }
}

class _DatoCorto extends StatelessWidget {
  const _DatoCorto({
    required this.icono,
    required this.etiqueta,
    required this.valor,
    this.ayuda,
  });

  final IconData icono;
  final String etiqueta;
  final String valor;
  final String? ayuda;

  @override
  Widget build(BuildContext context) {
    final contenido = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icono, size: 20, color: Tema.azul),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(etiqueta, style: Tema.etiqueta),
            Text(valor, style: const TextStyle(color: Tema.texto, fontWeight: FontWeight.w700)),
          ],
        ),
        if (ayuda != null) ...[
          const SizedBox(width: 4),
          const Icon(Icons.info_outline, size: 14, color: Tema.textoSuave),
        ],
      ],
    );
    return ayuda == null ? contenido : Tooltip(message: ayuda!, child: contenido);
  }
}

class _Etiqueta extends StatelessWidget {
  const _Etiqueta({required this.texto, required this.color, required this.fondo});

  final String texto;
  final Color color;
  final Color fondo;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(20)),
      child: Text(texto, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700)),
    );
  }
}

class _EstadoBadge extends StatelessWidget {
  const _EstadoBadge({required this.estado});

  final String estado;

  @override
  Widget build(BuildContext context) {
    final (color, fondo) = switch (estado) {
      'en_camino' => (Tema.azul, Tema.infoFondo),
      'entregado' => (Tema.bien, Tema.bienFondo),
      'cancelado' => (Tema.mal, Tema.malFondo),
      _ => (Tema.aviso, Tema.avisoFondo),
    };
    return _Etiqueta(texto: _estadoLabel(estado), color: color, fondo: fondo);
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
            const Icon(Icons.error_outline, size: 42, color: Tema.mal),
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
                FilledButton.tonal(onPressed: onRetry, child: const Text('Reintentar')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

String _estadoLabel(String estado) => switch (estado) {
  'en_camino' => 'En camino',
  'entregado' => 'Entregado',
  'cancelado' => 'Cancelado',
  _ => 'Registrado',
};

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
  'entregado' => Tema.bien,
  'cancelado' => Tema.mal,
  _ => Tema.azul,
};
