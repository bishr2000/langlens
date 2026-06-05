import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

import '../core/exceptions.dart';
import 'chat_message.dart';
import 'llm_provider.dart';
import 'llm_response.dart';

/// OpenAI-compatible LLM provider.
///
/// Works with OpenAI API, Azure OpenAI, and any OpenAI-compatible endpoint.
class OpenAIProvider extends LlmProvider {
  final String apiKey;
  final String baseUrl;
  final String? organization;
  final http.Client _httpClient;

  @override
  String get name => 'openai';

  OpenAIProvider({
    required this.apiKey,
    this.baseUrl = 'https://api.openai.com/v1',
    this.organization,
    http.Client? httpClient,
  }) : _httpClient = httpClient ?? http.Client();

  Map<String, String> get _headers => {
    'Authorization': 'Bearer $apiKey',
    'Content-Type': 'application/json',
    if (organization != null) 'OpenAI-Organization': organization!,
  };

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
      'temperature': temperature,
    };
    if (maxTokens != null) body['max_tokens'] = maxTokens;
    if (topP != null) body['top_p'] = topP;
    if (stop != null) body['stop'] = stop;
    if (tools != null) body['tools'] = tools;
    if (responseFormat != null) body['response_format'] = responseFormat;
    if (extra != null) body.addAll(extra);

    final response = await _httpClient.post(
      Uri.parse('$baseUrl/chat/completions'),
      headers: _headers,
      body: jsonEncode(body),
    );

    stopwatch.stop();

    if (response.statusCode == 429) {
      final retryAfter = response.headers['retry-after'];
      throw RateLimitException(
        provider: name,
        retryAfter: retryAfter != null
            ? Duration(seconds: int.parse(retryAfter))
            : null,
      );
    }

    if (response.statusCode != 200) {
      throw LlmProviderException(
        'API request failed: ${response.body}',
        provider: name,
        statusCode: response.statusCode,
      );
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final choice = (data['choices'] as List).first as Map<String, dynamic>;
    final usage = data['usage'] as Map<String, dynamic>? ?? {};
    final promptTokens = usage['prompt_tokens'] as int? ?? 0;
    final completionTokens = usage['completion_tokens'] as int? ?? 0;

    return LlmResponse(
      id: data['id'] as String? ?? const Uuid().v4(),
      provider: name,
      model: model,
      message: ChatMessage.fromJson(choice['message'] as Map<String, dynamic>),
      promptTokens: promptTokens,
      completionTokens: completionTokens,
      costUsd: calculateCost(model, promptTokens, completionTokens),
      latencyMs: stopwatch.elapsedMilliseconds,
      finishReason: choice['finish_reason'] as String?,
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
      'temperature': temperature,
      'stream': true,
    };
    if (maxTokens != null) body['max_tokens'] = maxTokens;
    if (topP != null) body['top_p'] = topP;
    if (stop != null) body['stop'] = stop;
    if (extra != null) body.addAll(extra);

    final request = http.Request('POST', Uri.parse('$baseUrl/chat/completions'));
    request.headers.addAll(_headers);
    request.body = jsonEncode(body);

    final streamedResponse = await _httpClient.send(request);

    if (streamedResponse.statusCode != 200) {
      final responseBody = await streamedResponse.stream.bytesToString();
      throw LlmProviderException(
        'Stream request failed: $responseBody',
        provider: name,
        statusCode: streamedResponse.statusCode,
      );
    }

    await for (final chunk in streamedResponse.stream
        .transform(utf8.decoder)
        .transform(const LineSplitter())) {
      if (chunk.isEmpty || chunk == 'data: [DONE]') continue;
      if (!chunk.startsWith('data: ')) continue;

      final data = jsonDecode(chunk.substring(6)) as Map<String, dynamic>;
      final choices = data['choices'] as List;
      if (choices.isEmpty) continue;

      final delta = choices.first['delta'] as Map<String, dynamic>? ?? {};
      yield LlmStreamChunk(
        id: data['id'] as String? ?? '',
        content: delta['content'] as String?,
        finishReason: choices.first['finish_reason'] as String?,
      );
    }
  }

  @override
  Future<List<String>> listModels() async {
    final response = await _httpClient.get(
      Uri.parse('$baseUrl/models'),
      headers: _headers,
    );
    if (response.statusCode != 200) return [];
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return (data['data'] as List)
        .map((m) => m['id'] as String)
        .toList()
      ..sort();
  }

  @override
  Future<bool> healthCheck() async {
    try {
      final models = await listModels();
      return models.isNotEmpty;
    } catch (_) {
      return false;
    }
  }
}
