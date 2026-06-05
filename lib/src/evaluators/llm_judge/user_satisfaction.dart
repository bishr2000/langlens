import '../evaluator_result.dart';
import 'llm_judge_evaluator.dart';

/// Evaluates overall user satisfaction with the response.
class UserSatisfactionEvaluator extends LlmJudgeEvaluator {
  @override
  String get name => 'user_satisfaction';

  @override
  String get description => 'LLM-as-judge user satisfaction evaluation';

  UserSatisfactionEvaluator({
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
    return '''Evaluate the likely user satisfaction with the AI's response.

**User Query:** $input

**AI Response:** $output

Rate satisfaction on a scale of 0-10 where:
- 0: User would be very frustrated (wrong, unhelpful, rude)
- 3: User would be disappointed (incomplete, confusing)
- 5: User would be neutral (adequate but unremarkable)
- 7: User would be satisfied (clear, helpful, well-organized)
- 10: User would be delighted (exceeds expectations, perfectly tailored)

Consider: tone, completeness, accuracy, formatting, and how well it anticipates follow-up needs.

Respond with JSON: {"score": <0-10>, "reasoning": "<explanation>"}''';
  }

  @override
  EvaluatorResult parseResponse(String response) {
    return parseStandardResponse(response, key: name);
  }
}
