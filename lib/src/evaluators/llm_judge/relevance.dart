import '../evaluator_result.dart';
import 'llm_judge_evaluator.dart';

/// Evaluates how relevant the output is to the input query.
class RelevanceEvaluator extends LlmJudgeEvaluator {
  @override
  String get name => 'relevance';

  @override
  String get description => 'LLM-as-judge relevance evaluation';

  RelevanceEvaluator({
    required super.provider,
    required super.model,
    super.temperature,
  });

  @override
  String buildPrompt({
    required String input,
    required String output,
    String? expectedOutput,
  }) {
    return '''Evaluate how relevant the AI's response is to the user's query.

**User Query:** $input

**AI Response:** $output

Rate the relevance on a scale of 0-10 where:
- 0: Completely irrelevant, off-topic
- 3: Tangentially related but mostly off-topic
- 5: Partially relevant, addresses some aspects
- 7: Mostly relevant, stays on topic
- 10: Perfectly relevant, directly addresses all aspects of the query

Respond with JSON: {"score": <0-10>, "reasoning": "<explanation>"}''';
  }

  @override
  EvaluatorResult parseResponse(String response) {
    return parseStandardResponse(response, key: name);
  }
}
