import '../models/flota.dart';
import '../repository/flota_repository.dart';

class FlotaService {
  FlotaService({FlotaRepository? repository})
    : _repository = repository ?? FlotaRepository();

  final FlotaRepository _repository;

  Future<Flota> obtenerFlota() => _repository.getFlota();
}
