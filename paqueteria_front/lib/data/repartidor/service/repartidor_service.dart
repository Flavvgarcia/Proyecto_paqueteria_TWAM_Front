import '../models/repartidor_ruta.dart';
import '../repository/repartidor_repository.dart';

class RepartidorService {
  RepartidorService({RepartidorRepository? repository})
    : _repository = repository ?? RepartidorRepository();

  final RepartidorRepository _repository;

  Future<RepartidorRuta> obtenerRuta(
    String vehiculoId, {
    required String motor,
  }) => _repository.obtenerRuta(vehiculoId, motor: motor);
}
