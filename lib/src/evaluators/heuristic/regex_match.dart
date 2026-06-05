import '../evaluator.dart';
import '../evaluator_result.dart';

/// Evaluates output against one or more regex patterns.
class RegexMatchEvaluator extends Evaluator {
  @override
  String get name => 'regex_match';

  @override
  String get description => 'Checks if output matches regex patterns';

  final List<RegExp> patterns;

  /// If true, all patterns must match. If false, any match is sufficient.
  final bool requireAll;

  RegexMatchEvaluator({
    required List<String> patterns,
    this.requireAll = false,
    bool caseSensitive = false,
  }) : patterns = patterns.map((p) => RegExp(p, caseSensitive: caseSensitive)).toList();

  @override
  Future<EvaluatorResult> evaluate({
    required String input,
    required String output,
    String? expectedOutput,
    Map<String, dynamic>? metadata,
  }) async {
    final matches = patterns.where((p) => p.hasMatch(output)).length;
    final total = patterns.length;

    double score;
    if (requireAll) {
      score = matches == total ? 1.0 : 0.0;
    } else {
      score = total > 0 ? matches / total : 1.0;
    }

    return EvaluatorResult(
      key: name,
      score: score,
      comment: '$matches/$total patterns matched',
      metadata: {'matches': matches, 'total': total},
    );
  }
}
