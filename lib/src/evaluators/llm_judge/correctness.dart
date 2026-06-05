import '../evaluator_result.dart';
import 'llm_judge_evaluator.dart';

/// Evaluates factual correctness of the output against an expected answer.
class CorrectnessEvaluator extends LlmJudgeEvaluator {
  @override
  String get name => 'correctness';

  @override
  String get description => 'LLM-as-judge correctness evaluation';

  @override
  bool get requiresExpectedOutput => true;

  CorrectnessEvaluator({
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
    return '''Evaluate the factual correctness of the AI's response.

**User Query:** $input

**AI Response:** $output

${expectedOutput != null ? '**Reference Answer:** $expectedOutput' : ''}

Rate the correctness on a scale of 0-10 where:
- 0: Completely wrong, fabricated, or contradicts the reference
- 3: Partially correct but has significant errors
- 5: Mostly correct with some inaccuracies  
- 7: Correct with minor issues
- 10: Perfectly correct, fully matches the reference answer

Respond with JSON: {"score": <0-10>, "reasoning": "<explanation>"}''';
  }

  @override
  EvaluatorResult parseResponse(String response) {
    return parseStandardResponse(response, key: name);
  }
}
