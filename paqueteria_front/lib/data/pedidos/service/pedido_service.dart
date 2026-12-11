import '../models/pedido.dart';
import '../models/pedido_create_request.dart';
import '../models/pedido_detalle.dart';
import '../repository/pedido_repository.dart';

/// Lo que el backend sabe hacer con los pedidos. No hay "editar" ni "borrar": un pedido
/// solo cambia de estado (registrado -> en camino -> entregado, o cancelado).
class PedidoService {
  PedidoService({PedidoRepository? repository})
    : _repository = repository ?? PedidoRepository();

  final PedidoRepository _repository;

  Future<List<Pedido>> listar() => _repository.getAll();

  /// Solo los pedidos de la cuenta con sesión (cliente).
  Future<List<Pedido>> misPedidos() => _repository.getMine();

  Future<PedidoDetalle> obtenerDetalle(String folio) =>
      _repository.getDetalle(folio);

  Future<void> actualizarEstado(String folio, String estado) =>
      _repository.updateEstado(folio, estado);

  /// Admin: buscarle vehículo ya a un pedido que espera en la cola.
  Future<void> asignarVehiculo(String folio) => _repository.asignarVehiculo(folio);

  /// Regresa el folio del pedido creado.
  Future<String?> crear(
    PedidoCreateRequest request, {
    required String idempotencyKey,
  }) => _repository.create(request, idempotencyKey: idempotencyKey);
}
