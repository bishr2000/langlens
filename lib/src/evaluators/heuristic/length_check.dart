import '../evaluator.dart';
import '../evaluator_result.dart';

/// Evaluates whether the output meets length requirements.
class LengthCheckEvaluator extends Evaluator {
  @override
  String get name => 'length_check';

  @override
  String get description => 'Checks if output length is within acceptable range';

  final int? minLength;
  final int? maxLength;
  final int? minWords;
  final int? maxWords;

  LengthCheckEvaluator({
    this.minLength,
    this.maxLength,
    this.minWords,
    this.maxWords,
  });

  @override
  Future<EvaluatorResult> evaluate({
    required String input,
    required String output,
    String? expectedOutput,
    Map<String, dynamic>? metadata,
  }) async {
    final charCount = output.length;
    final wordCount = output.trim().isEmpty
        ? 0
        : output.trim().split(RegExp(r'\s+')).length;

    final issues = <String>[];

    if (minLength != null && charCount < minLength!) {
      issues.add('Too short: $charCount chars (min: $minLength)');
    }
    if (maxLength != null && charCount > maxLength!) {
      issues.add('Too long: $charCount chars (max: $maxLength)');
    }
    if (minWords != null && wordCount < minWords!) {
      issues.add('Too few words: $wordCount (min: $minWords)');
    }
    if (maxWords != null && wordCount > maxWords!) {
      issues.add('Too many words: $wordCount (max: $maxWords)');
    }

    return EvaluatorResult(
      key: name,
      score: issues.isEmpty ? 1.0 : 0.0,
      comment: issues.isEmpty
          ? 'Length OK ($charCount chars, $wordCount words)'
          : issues.join('; '),
      metadata: {'char_count': charCount, 'word_count': wordCount},
    );
  }
}
