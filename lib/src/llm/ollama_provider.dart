import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

import '../core/exceptions.dart';
import 'chat_message.dart';
import 'llm_provider.dart';
import 'llm_response.dart';

/// Ollama local LLM provider.
///
/// Connects to a locally running Ollama instance.
/// Default URL: http://localhost:11434
class OllamaProvider extends LlmProvider {
  final String baseUrl;
  final http.Client _httpClient;

  @override
  String get name => 'ollama';

  OllamaProvider({
    this.baseUrl = 'http://localhost:11434',
    http.Client? httpClient,
  }) : _httpClient = httpClient ?? http.Client();

  @override
  Future<LlmResponse> complete({
    required List<ChatMessage> messages,
    required String model,
    double temperature = 0.7,
    int? maxTokens,
    double? topP,
    List<String>? stop,
    List<Map<String, dynamic>>? tools,
    Map<String, dynamic>? responseFormat,
    Map<String, dynamic>? extra,
  }) async {
    final stopwatch = Stopwatch()..start();

    final body = <String, dynamic>{
      'model': model,
      'messages': messages.map((m) => m.toJson()).toList(),
      'stream': false,
      'options': <String, dynamic>{
        'temperature': temperature,
        if (maxTokens != null) 'num_predict': maxTokens,
        if (topP != null) 'top_p': topP,
        if (stop != null) 'stop': stop,
      },
    };
    if (responseFormat != null) body['format'] = 'json';
    if (tools != null) body['tools'] = tools;
    if (extra != null) body.addAll(extra);

    final response = await _httpClient.post(
      Uri.parse('$baseUrl/api/chat'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );

    stopwatch.stop();

    if (response.statusCode != 200) {
      throw LlmProviderException(
        'Ollama request failed: ${response.body}',
        provider: name,
        statusCode: response.statusCode,
      );
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final message = data['message'] as Map<String, dynamic>;
    final promptTokens = data['prompt_eval_count'] as int? ?? 0;
    final completionTokens = data['eval_count'] as int? ?? 0;

    return LlmResponse(
      id: const Uuid().v4(),
      provider: name,
      model: model,
      message: ChatMessage.fromJson(message),
      promptTokens: promptTokens,
      completionTokens: completionTokens,
      costUsd: 0.0, // Local models are free
      latencyMs: stopwatch.elapsedMilliseconds,
      finishReason: data['done'] == true ? 'stop' : null,
      rawResponse: data,
      createdAt: DateTime.now(),
    );
  }

  @override
  Stream<LlmStreamChunk> stream({
    required List<ChatMessage> messages,
    required String model,
    double temperature = 0.7,
    int? maxTokens,
    double? topP,
    List<String>? stop,
    Map<String, dynamic>? extra,
  }) async* {
    final body = <String, dynamic>{
      'model': model,
      'messages': messages.map((m) => m.toJson()).toList(),
      'stream': true,
      'options': <String, dynamic>{
        'temperature': temperature,
        if (maxTokens != null) 'num_predict': maxTokens,
        if (topP != null) 'top_p': topP,
        if (stop != null) 'stop': stop,
      },
    };
    if (extra != null) body.addAll(extra);

    final request = http.Request('POST', Uri.parse('$baseUrl/api/chat'));
    request.headers['Content-Type'] = 'application/json';
    request.body = jsonEncode(body);

    final streamedResponse = await _httpClient.send(request);

    if (streamedResponse.statusCode != 200) {
      final responseBody = await streamedResponse.stream.bytesToString();
      throw LlmProviderException(
        'Ollama stream failed: $responseBody',
        provider: name,
        statusCode: streamedResponse.statusCode,
      );
    }

    await for (final chunk in streamedResponse.stream
        .transform(utf8.decoder)
        .transform(const LineSplitter())) {
      if (chunk.isEmpty) continue;
      final data = jsonDecode(chunk) as Map<String, dynamic>;
      final message = data['message'] as Map<String, dynamic>?;
      if (message != null) {
        yield LlmStreamChunk(
          id: '',
          content: message['content'] as String?,
          finishReason: data['done'] == true ? 'stop' : null,
        );
      }
    }
  }

  @override
  Future<List<String>> listModels() async {
    try {
      final response = await _httpClient.get(Uri.parse('$baseUrl/api/tags'));
      if (response.statusCode != 200) return [];
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return (data['models'] as List)
          .map((m) => m['name'] as String)
          .toList();
    } catch (_) {
      return [];
    }
  }

  @override
  Future<bool> healthCheck() async {
    try {
      final response = await _httpClient.get(Uri.parse(baseUrl));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Pull a model from the Ollama library.
  Future<void> pullModel(String model) async {
    await _httpClient.post(
      Uri.parse('$baseUrl/api/pull'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'name': model}),
    );
  }
}
