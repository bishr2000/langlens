import 'dart:convert';
import '../evaluator.dart';
import '../evaluator_result.dart';
import '../../llm/llm_provider.dart';
import '../../llm/chat_message.dart';

/// Base class for LLM-as-judge evaluators.
///
/// Uses an LLM to evaluate the quality of another LLM's output.
abstract class LlmJudgeEvaluator extends Evaluator {
  final LlmProvider provider;
  final String model;
  final double temperature;

  @override
  bool get requiresLlm => true;

  LlmJudgeEvaluator({
    required this.provider,
    required this.model,
    this.temperature = 0.0,
  });

  /// Build the judge prompt for evaluation.
  String buildPrompt({
    required String input,
    required String output,
    String? expectedOutput,
  });

  /// Parse the judge's response into a score and reasoning.
  EvaluatorResult parseResponse(String response);

  @override
  Future<EvaluatorResult> evaluate({
    required String input,
    required String output,
    String? expectedOutput,
    Map<String, dynamic>? metadata,
  }) async {
    final stopwatch = Stopwatch()..start();

    final prompt = buildPrompt(
      input: input,
      output: output,
      expectedOutput: expectedOutput,
    );

    final response = await provider.complete(
      messages: [
        const ChatMessage.system(
          'You are an impartial judge evaluating AI outputs. '
          'Always respond with valid JSON containing "score" (numeric) and "reasoning" (string).',
        ),
        ChatMessage.user(prompt),
      ],
      model: model,
      temperature: temperature,
      responseFormat: {'type': 'json_object'},
    );

    stopwatch.stop();
    final result = parseResponse(response.message.content);

    return EvaluatorResult(
      key: result.key,
      score: result.score,
      comment: result.comment,
      reasoning: result.reasoning,
      metadata: {
        ...result.metadata,
        'judge_model': model,
        'judge_provider': provider.name,
        'judge_tokens': response.totalTokens,
      },
      durationMs: stopwatch.elapsedMilliseconds,
    );
  }

  /// Helper to parse a standard judge JSON response.
  EvaluatorResult parseStandardResponse(
    String response, {
    required String key,
    double maxScore = 10.0,
  }) {
    try {
      // Try to extract JSON from the response
      String jsonStr = response;
      final jsonMatch = RegExp(r'\{[^{}]*\}').firstMatch(response);
      if (jsonMatch != null) {
        jsonStr = jsonMatch.group(0)!;
      }

      final data = jsonDecode(jsonStr) as Map<String, dynamic>;
      final rawScore = (data['score'] as num).toDouble();
      final reasoning = data['reasoning'] as String? ?? '';

      return EvaluatorResult(
        key: key,
        score: rawScore / maxScore,
        comment: 'Score: ${rawScore.toStringAsFixed(1)}/$maxScore',
        reasoning: reasoning,
      );
    } catch (e) {
      return EvaluatorResult(
        key: key,
        score: 0.0,
        comment: 'Failed to parse judge response',
        reasoning: response,
        metadata: {'parse_error': e.toString()},
      );
    }
  }

  /// Helper to parse a boolean judge response.
  EvaluatorResult parseBooleanResponse(
    String response, {
    required String key,
    bool invertScore = false,
  }) {
    try {
      String jsonStr = response;
      final jsonMatch = RegExp(r'\{[^{}]*\}').firstMatch(response);
      if (jsonMatch != null) {
        jsonStr = jsonMatch.group(0)!;
      }

      final data = jsonDecode(jsonStr) as Map<String, dynamic>;
      final detected = data['detected'] as bool? ?? data['score'] == 1;
      final reasoning = data['reasoning'] as String? ?? '';

      double score;
      if (invertScore) {
        score = detected ? 0.0 : 1.0; // e.g., PII detected = bad = 0
      } else {
        score = detected ? 1.0 : 0.0;
      }

      return EvaluatorResult(
        key: key,
        score: score,
        comment: detected ? 'Detected' : 'Not detected',
        reasoning: reasoning,
      );
    } catch (e) {
      return EvaluatorResult(
        key: key,
        score: 0.0,
        comment: 'Failed to parse judge response',
        reasoning: response,
        metadata: {'parse_error': e.toString()},
      );
    }
  }
}
