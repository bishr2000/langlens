/// Defines a tool that can be used by an LLM agent.
class LlmTool {
  /// Name of the tool.
  final String name;

  /// Description of what the tool does (shown to the LLM).
  final String description;

  /// JSON schema for the tool's parameters.
  final Map<String, dynamic> parameters;

  /// The function to execute when the tool is called.
  final Future<String> Function(Map<String, dynamic> args) execute;

  const LlmTool({
    required this.name,
    required this.description,
    required this.parameters,
    required this.execute,
  });

  /// Convert to OpenAI function calling format.
  Map<String, dynamic> toOpenAIFormat() => {
    'type': 'function',
    'function': {
      'name': name,
      'description': description,
      'parameters': parameters,
    },
  };

  /// Convert to Anthropic tool format.
  Map<String, dynamic> toAnthropicFormat() => {
    'name': name,
    'description': description,
    'input_schema': parameters,
  };

  /// Convert to Ollama tool format.
  Map<String, dynamic> toOllamaFormat() => toOpenAIFormat();

  @override
  String toString() => 'LlmTool($name)';
}

/// A collection of tools available to an agent.
class ToolKit {
  final List<LlmTool> tools;

  const ToolKit(this.tools);

  LlmTool? getByName(String name) {
    try {
      return tools.firstWhere((t) => t.name == name);
    } catch (_) {
      return null;
    }
  }

  List<Map<String, dynamic>> toOpenAIFormat() =>
      tools.map((t) => t.toOpenAIFormat()).toList();

  List<Map<String, dynamic>> toAnthropicFormat() =>
      tools.map((t) => t.toAnthropicFormat()).toList();
}
