import '../repository/assistant_repository.dart';

class AssistantService {
  AssistantService({AssistantRepository? repository})
    : _repository = repository ?? AssistantRepository();

  final AssistantRepository _repository;

  Future<Map<String, dynamic>> sendMessage(
    String message, {
    String? folio,
  }) => _repository.sendMessage(message, folio: folio);
}
