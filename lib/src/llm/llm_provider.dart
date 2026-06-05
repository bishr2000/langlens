import 'chat_message.dart';
import 'llm_response.dart';

/// Cost per 1K tokens for common models (input, output).
const Map<String, List<double>> modelCosts = {
  // OpenAI
  'gpt-4o': [0.0025, 0.01],
  'gpt-4o-mini': [0.00015, 0.0006],
  'gpt-4-turbo': [0.01, 0.03],
  'gpt-4': [0.03, 0.06],
  'gpt-3.5-turbo': [0.0005, 0.0015],
  'o1': [0.015, 0.06],
  'o1-mini': [0.003, 0.012],
  // Anthropic
  'claude-sonnet-4-20250514': [0.003, 0.015],
  'claude-3-5-sonnet-20241022': [0.003, 0.015],
  'claude-3-haiku-20240307': [0.00025, 0.00125],
  'claude-3-opus-20240229': [0.015, 0.075],
  // Google
  'gemini-1.5-pro': [0.00125, 0.005],
  'gemini-1.5-flash': [0.000075, 0.0003],
  'gemini-2.0-flash': [0.0001, 0.0004],
};

/// Abstract base class for LLM providers.
///
/// Implement this to add support for any LLM service (cloud or local).
abstract class LlmProvider {
  /// Human-readable name of this provider (e.g., 'openai', 'ollama').
  String get name;

  /// Send a completion request to the LLM.
  ///
  /// [messages] - The conversation history.
  /// [model] - The model to use.
  /// [temperature] - Sampling temperature (0.0-2.0).
  /// [maxTokens] - Maximum tokens to generate.
  /// [topP] - Nucleus sampling parameter.
  /// [stop] - Stop sequences.
  /// [tools] - Tool/function definitions for function calling.
  /// [responseFormat] - Desired response format (e.g., json_object).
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
  });

  /// Stream a completion response token by token.
  Stream<LlmStreamChunk> stream({
    required List<ChatMessage> messages,
    required String model,
    double temperature = 0.7,
    int? maxTokens,
    double? topP,
    List<String>? stop,
    Map<String, dynamic>? extra,
  });

  /// List available models from this provider.
  Future<List<String>> listModels();

  /// Calculate cost for a given model and token counts.
  double? calculateCost(String model, int promptTokens, int completionTokens) {
    final costs = modelCosts[model];
    if (costs == null) return null;
    return (promptTokens / 1000 * costs[0]) +
        (completionTokens / 1000 * costs[1]);
  }

  /// Verify connectivity to the provider.
  Future<bool> healthCheck();
}
