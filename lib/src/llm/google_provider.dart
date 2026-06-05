import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

import '../core/exceptions.dart';
import 'chat_message.dart';
import 'llm_provider.dart';
import 'llm_response.dart';

/// Google Gemini LLM provider.
class GoogleProvider extends LlmProvider {
  final String apiKey;
  final String baseUrl;
  final http.Client _httpClient;

  @override
  String get name => 'google';

  GoogleProvider({
    required this.apiKey,
    this.baseUrl = 'https://generativelanguage.googleapis.com/v1beta',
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

    // Convert ChatMessage format to Gemini format
    String? systemInstruction;
    final contents = <Map<String, dynamic>>[];
    for (final msg in messages) {
      if (msg.role == 'system') {
        systemInstruction = msg.content;
      } else {
        contents.add({
          'role': msg.role == 'assistant' ? 'model' : 'user',
          'parts': [{'text': msg.content}],
        });
      }
    }

    final body = <String, dynamic>{
      'contents': contents,
      'generationConfig': {
        'temperature': temperature,
        if (maxTokens != null) 'maxOutputTokens': maxTokens,
        if (topP != null) 'topP': topP,
        if (stop != null) 'stopSequences': stop,
      },
    };
    if (systemInstruction != null) {
      body['systemInstruction'] = {
        'parts': [{'text': systemInstruction}],
      };
    }
    if (extra != null) body.addAll(extra);

    final url = '$baseUrl/models/$model:generateContent?key=$apiKey';
    final response = await _httpClient.post(
      Uri.parse(url),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );

    stopwatch.stop();

    if (response.statusCode == 429) {
      throw RateLimitException(provider: name);
    }

    if (response.statusCode != 200) {
      throw LlmProviderException(
        'Gemini request failed: ${response.body}',
        provider: name,
        statusCode: response.statusCode,
      );
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = data['candidates'] as List;
    final content2 = candidates.first['content'] as Map<String, dynamic>;
    final text = (content2['parts'] as List)
        .map((p) => p['text'] as String? ?? '')
        .join();

    final usageMeta = data['usageMetadata'] as Map<String, dynamic>? ?? {};
    final promptTokens = usageMeta['promptTokenCount'] as int? ?? 0;
    final completionTokens = usageMeta['candidatesTokenCount'] as int? ?? 0;

    return LlmResponse(
      id: const Uuid().v4(),
      provider: name,
      model: model,
      message: ChatMessage.assistant(text),
      promptTokens: promptTokens,
      completionTokens: completionTokens,
      costUsd: calculateCost(model, promptTokens, completionTokens),
      latencyMs: stopwatch.elapsedMilliseconds,
      finishReason: candidates.first['finishReason'] as String?,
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
    String? systemInstruction;
    final contents = <Map<String, dynamic>>[];
    for (final msg in messages) {
      if (msg.role == 'system') {
        systemInstruction = msg.content;
      } else {
        contents.add({
          'role': msg.role == 'assistant' ? 'model' : 'user',
          'parts': [{'text': msg.content}],
        });
      }
    }

    final body = <String, dynamic>{
      'contents': contents,
      'generationConfig': {
        'temperature': temperature,
        if (maxTokens != null) 'maxOutputTokens': maxTokens,
        if (topP != null) 'topP': topP,
        if (stop != null) 'stopSequences': stop,
      },
    };
    if (systemInstruction != null) {
      body['systemInstruction'] = {
        'parts': [{'text': systemInstruction}],
      };
    }
    if (extra != null) body.addAll(extra);

    final url = '$baseUrl/models/$model:streamGenerateContent?alt=sse&key=$apiKey';
    final request = http.Request('POST', Uri.parse(url));
    request.headers['Content-Type'] = 'application/json';
    request.body = jsonEncode(body);

    final streamedResponse = await _httpClient.send(request);

    if (streamedResponse.statusCode != 200) {
      final responseBody = await streamedResponse.stream.bytesToString();
      throw LlmProviderException(
        'Gemini stream failed: $responseBody',
        provider: name,
        statusCode: streamedResponse.statusCode,
      );
    }

    await for (final chunk in streamedResponse.stream
        .transform(utf8.decoder)
        .transform(const LineSplitter())) {
      if (chunk.isEmpty || !chunk.startsWith('data: ')) continue;
      final data = jsonDecode(chunk.substring(6)) as Map<String, dynamic>;
      final candidates = data['candidates'] as List?;
      if (candidates != null && candidates.isNotEmpty) {
        final content2 = candidates.first['content'] as Map<String, dynamic>;
        final text = (content2['parts'] as List)
            .map((p) => p['text'] as String? ?? '')
            .join();
        yield LlmStreamChunk(
          id: '',
          content: text,
          finishReason: candidates.first['finishReason'] as String?,
        );
      }
    }
  }

  @override
  Future<List<String>> listModels() async {
    try {
      final response = await _httpClient.get(
        Uri.parse('$baseUrl/models?key=$apiKey'),
      );
      if (response.statusCode != 200) return [];
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return (data['models'] as List)
          .map((m) => (m['name'] as String).replaceFirst('models/', ''))
          .toList();
    } catch (_) {
      return [];
    }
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
