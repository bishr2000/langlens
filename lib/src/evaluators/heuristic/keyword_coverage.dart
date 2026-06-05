import '../evaluator.dart';
import '../evaluator_result.dart';

/// Evaluates whether expected keywords appear in the output.
class KeywordCoverageEvaluator extends Evaluator {
  @override
  String get name => 'keyword_coverage';

  @override
  String get description => 'Checks if expected keywords appear in the output';

  /// Keywords to check for in the output.
  final List<String> keywords;

  /// Whether matching should be case-insensitive.
  final bool caseInsensitive;

  KeywordCoverageEvaluator({
    required this.keywords,
    this.caseInsensitive = true,
  });

  @override
  Future<EvaluatorResult> evaluate({
    required String input,
    required String output,
    String? expectedOutput,
    Map<String, dynamic>? metadata,
  }) async {
    final stopwatch = Stopwatch()..start();
    final checkOutput = caseInsensitive ? output.toLowerCase() : output;
    final found = <String>[];
    final missing = <String>[];

    for (final keyword in keywords) {
      final checkKeyword =
          caseInsensitive ? keyword.toLowerCase() : keyword;
      if (checkOutput.contains(checkKeyword)) {
        found.add(keyword);
      } else {
        missing.add(keyword);
      }
    }

    final score = keywords.isEmpty ? 1.0 : found.length / keywords.length;
    stopwatch.stop();

    return EvaluatorResult(
      key: name,
      score: score,
      comment: missing.isEmpty
          ? 'All ${keywords.length} keywords found'
          : 'Missing keywords: ${missing.join(", ")}',
      metadata: {'found': found, 'missing': missing},
      durationMs: stopwatch.elapsedMilliseconds,
    );
  }
}
