import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../data/asistente/assistant_folio.dart';
import '../data/asistente/service/assistant_service.dart';

class AdminAssistantShell extends StatefulWidget {
  const AdminAssistantShell({
    required this.child,
    this.detailFolio,
    super.key,
  });

  final Widget child;
  final String? detailFolio;

  @override
  State<AdminAssistantShell> createState() => _AdminAssistantShellState();
}

class _AdminAssistantShellState extends State<AdminAssistantShell> {
  String? _currentFolio;
  bool _isOpen = false;
  bool _sending = false;
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  final _service = AssistantService();
  final List<_ChatMessage> _messages = [
    const _ChatMessage(
      text:
          '¡Hola! Pregúntame por tus pedidos: dónde van, cuándo llegan, cuánto costaron o por qué van en ese vehículo. También sé de tarifas, límites de cada vehículo, clima y cobertura.',
      isAssistant: true,
    ),
  ];
  List<String> _suggestions = const [
    '¿Dónde está mi pedido?',
    '¿Cuánto cuesta mandar 3 kg a 5 km?',
    '¿Va a llover a las 5?',
    '¿El dron puede llevar 3 kg?',
  ];

  @override
  void initState() {
    super.initState();
    _currentFolio = _validDetailFolio(widget.detailFolio);
  }

  @override
  void didUpdateWidget(covariant AdminAssistantShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    final detailFolio = _validDetailFolio(widget.detailFolio);
    if (detailFolio != null && detailFolio != _currentFolio) {
      _currentFolio = detailFolio;
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  String? _validDetailFolio(String? folio) {
    if (folio == null) return null;
    return extractAssistantFolio(folio);
  }

  Future<void> _send([String? suggestion]) async {
    if (_sending) return;
    final message = (suggestion == null || suggestion.isEmpty
            ? _messageController.text
            : suggestion)
        .trim();
    if (message.isEmpty) return;

    final detectedFolio = extractAssistantFolio(message);
    final requestFolio = detectedFolio ?? _currentFolio;
    setState(() {
      _sending = true;
      _messages.add(_ChatMessage(text: message, isAssistant: false));
      _suggestions = const [];
    });
    _messageController.clear();
    _scrollToBottom();

    try {
      final response = await _service.sendMessage(
        message,
        folio: requestFolio,
      );
      final answer = response['respuesta'];
      if (answer is! String || answer.trim().isEmpty) {
        throw const FormatException(
          'El asistente no devolvio una respuesta legible.',
        );
      }

      final rawData = response['datos'];
      final responseFolio = response['folio'];
      final validResponseFolio = responseFolio is String
          ? extractAssistantFolio(responseFolio)
          : null;
      final rawSuggestions = response['sugerencias'];
      final suggestions = rawSuggestions is List
          ? rawSuggestions.whereType<String>().toList()
          : const <String>[];
      // Qué entendió el clasificador (TF-IDF + regresión logística) y qué tan seguro estaba.
      final intent = response['intencion'];
      final confidence = response['confianza'];
      final byRule = response['por_regla_de_dominio'] == true;
      if (!mounted) return;
      setState(() {
        _messages.add(
          _ChatMessage(
            text: answer,
            isAssistant: true,
            intent: intent is String ? intent : null,
            confidence: confidence is num ? confidence.toDouble() : null,
            byRule: byRule,
          ),
        );
        if (rawData is Map && validResponseFolio != null) {
          _currentFolio = validResponseFolio;
        } else if (rawData is Map && detectedFolio != null) {
          _currentFolio = detectedFolio;
        }
        _suggestions = suggestions.isNotEmpty
            ? suggestions
            : const [
                '¿Dónde está mi pedido?',
                '¿Cuánto cuesta mandar 3 kg a 5 km?',
                '¿Va a llover a las 5?',
                '¿El dron puede llevar 3 kg?',
              ];
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _messages.add(
          _ChatMessage(
            text: _errorMessage(error),
            isAssistant: true,
            isError: true,
          ),
        );
        _suggestions = const [];
      });
    } finally {
      if (mounted) {
        setState(() => _sending = false);
        _scrollToBottom();
      }
    }
  }

  String _errorMessage(Object error) {
    if (error is DioException) {
      final response = error.response?.data;
      if (response is Map) {
        final message = response['error'] ?? response['message'];
        if (message is String && message.isNotEmpty) return message;
      }
      if (error.response?.statusCode != null) {
        return 'No se pudo consultar al asistente (HTTP ${error.response!.statusCode}).';
      }
      if (error.type == DioExceptionType.connectionError) {
        return 'No se pudo conectar con el servidor. Intenta de nuevo.';
      }
    }
    return 'No se pudo enviar el mensaje: $error';
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth < 430
            ? constraints.maxWidth - 24
            : 380.0;
        final height = constraints.maxHeight < 640
            ? constraints.maxHeight - 24
            : 560.0;
        return Stack(
          fit: StackFit.expand,
          children: [
            widget.child,
            if (_isOpen)
              Positioned(
                right: constraints.maxWidth < 430 ? 12 : 20,
                bottom: constraints.maxWidth < 430 ? 12 : 20,
                width: width,
                height: height,
                child: _AssistantChatPanel(
                  messages: _messages,
                  suggestions: _suggestions,
                  currentFolio: _currentFolio,
                  sending: _sending,
                  messageController: _messageController,
                  scrollController: _scrollController,
                  onClose: () => setState(() => _isOpen = false),
                  onSend: _send,
                ),
              )
            else
              Positioned(
                right: 20,
                bottom: 20,
                child: _AssistantLauncher(
                  onPressed: () => setState(() => _isOpen = true),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _AssistantChatPanel extends StatelessWidget {
  const _AssistantChatPanel({
    required this.messages,
    required this.suggestions,
    required this.currentFolio,
    required this.sending,
    required this.messageController,
    required this.scrollController,
    required this.onClose,
    required this.onSend,
  });

  final List<_ChatMessage> messages;
  final List<String> suggestions;
  final String? currentFolio;
  final bool sending;
  final TextEditingController messageController;
  final ScrollController scrollController;
  final VoidCallback onClose;
  final ValueChanged<String> onSend;

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 18,
      color: const Color(0xFFF1F3F8),
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            height: 64,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            color: const Color(0xFF172544),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Asistente',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Entrenado con el corpus · contesta con datos reales',
                        style: TextStyle(
                          color: Color(0xFFD2D9E7),
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onClose,
                  tooltip: 'Cerrar asistente',
                  icon: const Icon(Icons.close, color: Colors.white),
                  style: IconButton.styleFrom(
                    side: const BorderSide(color: Color(0xFF63718A)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(7),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
              itemCount: messages.length + (sending ? 1 : 0),
              itemBuilder: (context, index) {
                if (index >= messages.length) {
                  return const _TypingIndicator();
                }
                return _MessageBubble(message: messages[index]);
              },
            ),
          ),
          if (suggestions.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(10, 7, 10, 8),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFE1E6F2))),
              ),
              child: Wrap(
                spacing: 6,
                runSpacing: 4,
                children: suggestions
                    .map(
                      (suggestion) => ActionChip(
                        label: Text(suggestion),
                        onPressed: sending ? null : () => onSend(suggestion),
                        backgroundColor: const Color(0xFFE8F0FF),
                        side: BorderSide.none,
                        labelStyle: const TextStyle(
                          color: Color(0xFF2857B2),
                          fontSize: 11,
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                    )
                    .toList(),
              ),
            ),
          Container(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Color(0xFFE1E6F2))),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (currentFolio != null) ...[
                  Padding(
                    padding: const EdgeInsets.only(left: 2, bottom: 6),
                    child: Text(
                      'Hablando del pedido $currentFolio',
                      style: const TextStyle(
                        color: Color(0xFF687494),
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: messageController,
                        enabled: !sending,
                        minLines: 1,
                        maxLines: 3,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => onSend(''),
                        decoration: InputDecoration(
                          hintText: 'Escribe tu pregunta...',
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 13,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(9),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 44,
                      child: FilledButton(
                        onPressed: sending ? null : () => onSend(''),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF246BF2),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(9),
                          ),
                        ),
                        child: const Text('Enviar'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});

  final _ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final assistant = message.isAssistant;
    return Align(
      alignment: assistant ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 310),
        margin: const EdgeInsets.only(bottom: 9),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: assistant
              ? Colors.white
              : const Color(0xFFE5EEFF),
          border: assistant
              ? Border.all(color: const Color(0xFFDCE3EF))
              : null,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message.text,
              style: TextStyle(
                color: message.isError
                    ? const Color(0xFFB42318)
                    : const Color(0xFF18294D),
                fontSize: 13,
                height: 1.45,
              ),
            ),
            if (message.intent != null) ...[
              const SizedBox(height: 6),
              Tooltip(
                message: message.byRule
                    ? 'Lo decidió una regla del dominio: la pregunta no es del negocio.'
                    : 'Intención que detectó el clasificador (TF-IDF + regresión '
                          'logística, entrenado con el corpus) y su confianza.',
                child: Text(
                  'entendí: ${message.intent!.replaceAll('_', ' ')}'
                  '${message.confidence == null ? '' : ' · ${(message.confidence! * 100).round()}%'}'
                  '${message.byRule ? ' · por regla' : ''}',
                  style: const TextStyle(
                    color: Color(0xFF687494),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TypingIndicator extends StatelessWidget {
  const _TypingIndicator();

  @override
  Widget build(BuildContext context) {
    return const Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 10),
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }
}

class _AssistantLauncher extends StatelessWidget {
  const _AssistantLauncher({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 10,
      color: const Color(0xFF246BF2),
      borderRadius: BorderRadius.circular(26),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(26),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.chat_bubble, color: Colors.white, size: 15),
              SizedBox(width: 8),
              Text(
                'Asistente',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChatMessage {
  const _ChatMessage({
    required this.text,
    required this.isAssistant,
    this.isError = false,
    this.intent,
    this.confidence,
    this.byRule = false,
  });

  final String text;
  final bool isAssistant;
  final bool isError;

  /// Lo que entendió el clasificador del asistente (solo en sus respuestas).
  final String? intent;
  final double? confidence;
  final bool byRule;
}
