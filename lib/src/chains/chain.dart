/// Base class for composable chains.
abstract class Chain {
  String get name;

  /// Execute the chain with input and return output.
  Future<Map<String, dynamic>> invoke(Map<String, dynamic> input);

  /// Pipe operator to compose chains sequentially.
  Chain operator |(Chain other) => _PipedChain(this, other);
}

class _PipedChain extends Chain {
  final Chain first;
  final Chain second;

  _PipedChain(this.first, this.second);

  @override
  String get name => '${first.name} | ${second.name}';

  @override
  Future<Map<String, dynamic>> invoke(Map<String, dynamic> input) async {
    final intermediate = await first.invoke(input);
    return second.invoke({...input, ...intermediate});
  }
}

/// A chain step that calls an LLM.
class LlmChainStep extends Chain {
  @override
  final String name;
  final String provider;
  final String model;
  final String promptTemplate;
  final String outputKey;
  final Future<String> Function(String provider, String model, String prompt) _completeFn;

  LlmChainStep({
    required this.name,
    required this.provider,
    required this.model,
    required this.promptTemplate,
    this.outputKey = 'output',
    required Future<String> Function(String provider, String model, String prompt) completeFn,
  }) : _completeFn = completeFn;

  @override
  Future<Map<String, dynamic>> invoke(Map<String, dynamic> input) async {
    // Substitute variables in prompt template
    var prompt = promptTemplate;
    for (final entry in input.entries) {
      prompt = prompt.replaceAll('{${entry.key}}', entry.value.toString());
    }

    final result = await _completeFn(provider, model, prompt);
    return {outputKey: result};
  }
}

/// A chain step that runs a custom function.
class FunctionChainStep extends Chain {
  @override
  final String name;
  final Future<Map<String, dynamic>> Function(Map<String, dynamic> input) _fn;

  FunctionChainStep({
    required this.name,
    required Future<Map<String, dynamic>> Function(Map<String, dynamic> input) fn,
  }) : _fn = fn;

  @override
  Future<Map<String, dynamic>> invoke(Map<String, dynamic> input) => _fn(input);
}
