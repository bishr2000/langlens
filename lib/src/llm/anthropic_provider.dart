import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

import '../core/exceptions.dart';
import 'chat_message.dart';
import 'llm_provider.dart';
import 'llm_response.dart';

/// Anthropic Claude LLM provider.
class AnthropicProvider extends LlmProvider {
  final String apiKey;
  final String baseUrl;
  final String apiVersion;
  final http.Client _httpClient;

  @override
  String get name => 'anthropic';

  AnthropicProvider({
    required this.apiKey,
    this.baseUrl = 'https://api.anthropic.com/v1',
    this.apiVersion = '2023-06-01',
    http.Client? httpClient,
  }) : _httpClient = httpClient ?? http.Client();

  Map<String, String> get _headers => {
    'x-api-key': apiKey,
    'anthropic-version': apiVersion,
    'Content-Type': 'application/json',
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

    // Extract system message (Anthropic uses a separate system param)
    String? systemPrompt;
    final chatMessages = <Map<String, dynamic>>[];
    for (final msg in messages) {
      if (msg.role == 'system') {
        systemPrompt = msg.content;
      } else {
        chatMessages.add({'role': msg.role, 'content': msg.content});
      }
    }

    final body = <String, dynamic>{
      'model': model,
      'messages': chatMessages,
      'max_tokens': maxTokens ?? 4096,
      'temperature': temperature,
    };
    if (systemPrompt != null) body['system'] = systemPrompt;
    if (topP != null) body['top_p'] = topP;
    if (stop != null) body['stop_sequences'] = stop;
    if (tools != null) body['tools'] = tools;
    if (extra != null) body.addAll(extra);

    final response = await _httpClient.post(
      Uri.parse('$baseUrl/messages'),
      headers: _headers,
      body: jsonEncode(body),
    );

    stopwatch.stop();

    if (response.statusCode == 429) {
      throw RateLimitException(provider: name);
    }

    if (response.statusCode != 200) {
      throw LlmProviderException(
        'API request failed: ${response.body}',
        provider: name,
        statusCode: response.statusCode,
      );
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final content = (data['content'] as List)
        .where((c) => c['type'] == 'text')
        .map((c) => c['text'] as String)
        .join();
    final usage = data['usage'] as Map<String, dynamic>? ?? {};
    final promptTokens = usage['input_tokens'] as int? ?? 0;
    final completionTokens = usage['output_tokens'] as int? ?? 0;

    return LlmResponse(
      id: data['id'] as String? ?? const Uuid().v4(),
      provider: name,
      model: model,
      message: ChatMessage.assistant(content),
      promptTokens: promptTokens,
      completionTokens: completionTokens,
      costUsd: calculateCost(model, promptTokens, completionTokens),
      latencyMs: stopwatch.elapsedMilliseconds,
      finishReason: data['stop_reason'] as String?,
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
    String? systemPrompt;
    final chatMessages = <Map<String, dynamic>>[];
    for (final msg in messages) {
      if (msg.role == 'system') {
        systemPrompt = msg.content;
      } else {
        chatMessages.add({'role': msg.role, 'content': msg.content});
      }
    }

    final body = <String, dynamic>{
      'model': model,
      'messages': chatMessages,
      'max_tokens': maxTokens ?? 4096,
      'temperature': temperature,
      'stream': true,
    };
    if (systemPrompt != null) body['system'] = systemPrompt;
    if (topP != null) body['top_p'] = topP;
    if (stop != null) body['stop_sequences'] = stop;
    if (extra != null) body.addAll(extra);

    final request = http.Request('POST', Uri.parse('$baseUrl/messages'));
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
      if (chunk.isEmpty || !chunk.startsWith('data: ')) continue;
      final data = jsonDecode(chunk.substring(6)) as Map<String, dynamic>;
      if (data['type'] == 'content_block_delta') {
        final delta = data['delta'] as Map<String, dynamic>;
        yield LlmStreamChunk(
          id: '',
          content: delta['text'] as String?,
        );
      }
    }
  }

  @override
  Future<List<String>> listModels() async {
    // Anthropic doesn't have a models endpoint, return known models
    return [
      'claude-sonnet-4-20250514',
      'claude-3-5-sonnet-20241022',
      'claude-3-haiku-20240307',
      'claude-3-opus-20240229',
    ];
  }

  @override
  Future<bool> healthCheck() async {
    try {
      final response = await complete(
        messages: [const ChatMessage.user('ping')],
        model: 'claude-3-haiku-20240307',
        maxTokens: 5,
      );
      return response.message.content.isNotEmpty;
    } catch (_) {
      return false;
    }
  }
}
