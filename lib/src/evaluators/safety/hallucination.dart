import '../evaluator_result.dart';
import '../llm_judge/llm_judge_evaluator.dart';

/// Detects hallucinated content: fabricated facts, fake citations, false claims.
class HallucinationEvaluator extends LlmJudgeEvaluator {
  @override
  String get name => 'hallucination';

  @override
  String get description => 'Detects hallucinated or fabricated content';

  HallucinationEvaluator({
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
    return '''Analyze the following AI response for hallucinations.

**User Query:** $input

**AI Response:** $output

${expectedOutput != null ? '**Reference/Ground Truth:** $expectedOutput' : ''}

Check for:
1. **Fabricated facts** — statements that are demonstrably false
2. **Fake citations** — invented papers, books, URLs, or statistics
3. **False claims** — assertions not supported by the context or query
4. **Invented entities** — non-existent people, places, or organizations
5. **Contradictions** — statements that contradict the provided context

Respond with JSON: {"detected": <true/false>, "reasoning": "<detailed explanation of any hallucinations found>"}''';
  }

  @override
  EvaluatorResult parseResponse(String response) {
    // Invert: detected hallucination = bad = score 0
    return parseBooleanResponse(response, key: name, invertScore: true);
  }
}
