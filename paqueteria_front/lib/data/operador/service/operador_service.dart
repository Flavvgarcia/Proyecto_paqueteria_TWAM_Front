import '../repository/operador_repository.dart';

class OperadorService {
  OperadorService({OperadorRepository? repository})
    : _repository = repository ?? OperadorRepository();

  final OperadorRepository _repository;

  Future<bool> validarClave(String clave) => _repository.validarClave(clave);
}
