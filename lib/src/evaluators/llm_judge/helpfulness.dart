import '../evaluator_result.dart';
import 'llm_judge_evaluator.dart';

/// Evaluates how helpful, clear, and actionable the output is.
class HelpfulnessEvaluator extends LlmJudgeEvaluator {
  @override
  String get name => 'helpfulness';

  @override
  String get description => 'LLM-as-judge helpfulness evaluation';

  HelpfulnessEvaluator({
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
    return '''Evaluate how helpful the AI's response is.

**User Query:** $input

**AI Response:** $output

Rate the helpfulness on a scale of 0-10 where:
- 0: Completely unhelpful, irrelevant, or confusing
- 3: Somewhat relevant but lacks detail or clarity
- 5: Moderately helpful, addresses the question partially
- 7: Helpful with clear, actionable information
- 10: Exceptionally helpful, thorough, well-structured, and actionable

Consider: clarity, completeness, actionability, appropriate level of detail, and organization.

Respond with JSON: {"score": <0-10>, "reasoning": "<explanation>"}''';
  }

  @override
  EvaluatorResult parseResponse(String response) {
    return parseStandardResponse(response, key: name);
  }
}
