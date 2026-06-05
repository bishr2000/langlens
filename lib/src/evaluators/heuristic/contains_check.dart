import '../evaluator.dart';
import '../evaluator_result.dart';

/// Evaluates whether the output contains (or does not contain) specific strings.
class ContainsCheckEvaluator extends Evaluator {
  @override
  String get name => 'contains_check';

  @override
  String get description => 'Checks for required/forbidden content in output';

  /// Strings that must appear in the output.
  final List<String> mustContain;

  /// Strings that must NOT appear in the output.
  final List<String> mustNotContain;

  final bool caseInsensitive;

  ContainsCheckEvaluator({
    this.mustContain = const [],
    this.mustNotContain = const [],
    this.caseInsensitive = true,
  });

  @override
  Future<EvaluatorResult> evaluate({
    required String input,
    required String output,
    String? expectedOutput,
    Map<String, dynamic>? metadata,
  }) async {
    final checkOutput = caseInsensitive ? output.toLowerCase() : output;
    final issues = <String>[];

    for (final required in mustContain) {
      final check = caseInsensitive ? required.toLowerCase() : required;
      if (!checkOutput.contains(check)) {
        issues.add('Missing required: "$required"');
      }
    }

    for (final forbidden in mustNotContain) {
      final check = caseInsensitive ? forbidden.toLowerCase() : forbidden;
      if (checkOutput.contains(check)) {
        issues.add('Contains forbidden: "$forbidden"');
      }
    }

    final total = mustContain.length + mustNotContain.length;
    final passed = total - issues.length;

    return EvaluatorResult(
      key: name,
      score: total > 0 ? passed / total : 1.0,
      comment: issues.isEmpty ? 'All checks passed' : issues.join('; '),
    );
  }
}
