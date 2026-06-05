import 'dart:convert';
import '../evaluator.dart';
import '../evaluator_result.dart';

/// Evaluates whether the output is valid JSON.
class JsonValidityEvaluator extends Evaluator {
  @override
  String get name => 'json_validity';

  @override
  String get description => 'Checks if output is valid JSON';

  /// Optional JSON schema keys that must be present.
  final List<String>? requiredKeys;

  JsonValidityEvaluator({this.requiredKeys});

  @override
  Future<EvaluatorResult> evaluate({
    required String input,
    required String output,
    String? expectedOutput,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      final parsed = jsonDecode(output);

      if (requiredKeys != null && parsed is Map<String, dynamic>) {
        final missing =
            requiredKeys!.where((k) => !parsed.containsKey(k)).toList();
        if (missing.isNotEmpty) {
          return EvaluatorResult(
            key: name,
            score: 0.5,
            comment: 'Valid JSON but missing keys: ${missing.join(", ")}',
            metadata: {'missing_keys': missing},
          );
        }
      }

      return EvaluatorResult(
        key: name,
        score: 1.0,
        comment: 'Valid JSON (${parsed is List ? 'array' : parsed.runtimeType})',
      );
    } on FormatException catch (e) {
      return EvaluatorResult(
        key: name,
        score: 0.0,
        comment: 'Invalid JSON: ${e.message}',
      );
    }
  }
}
