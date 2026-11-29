import '../models/pedido.dart';
import '../models/pedido_create_request.dart';
import '../models/pedido_detalle.dart';
import '../repository/pedido_repository.dart';

class PedidoService {
  PedidoService({PedidoRepository? repository})
    : _repository = repository ?? PedidoRepository();

  final PedidoRepository _repository;

  Future<List<Pedido>> listar() => _repository.getAll(); //Funciona

  Future<Pedido> obtener(String key) => _repository.getById(key); //Funciona

  Future<PedidoDetalle> obtenerDetalle(String folio) =>
      _repository.getDetalle(folio);

  Future<void> actualizarEstado(String folio, String estado) =>
      _repository.updateEstado(folio, estado);

  Future<void> crear(
    PedidoCreateRequest request, {
    required String idempotencyKey,
  }) => _repository.create(request, idempotencyKey: idempotencyKey);

  Future<Pedido> actualizar(String key, Pedido pedido) => //Funciona
      _repository.update(key, pedido);

  Future<void> eliminar(String key) =>
      _repository.delete(key); //Method Invalid: Eliminar un pedido por su clave
}
