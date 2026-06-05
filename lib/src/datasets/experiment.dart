import 'package:uuid/uuid.dart';
import 'dataset.dart';
import 'dataset_item.dart';
import '../evaluators/evaluator.dart';
import '../evaluators/evaluator_result.dart';

/// The task function type for experiments.
/// Takes a dataset item's input and returns the LLM output string.
typedef ExperimentTask = Future<String> Function(Map<String, dynamic> input);

/// Result of running an experiment.
class ExperimentResult {
  final String id;
  final String name;
  final String datasetId;
  final DateTime startTime;
  final DateTime endTime;
  final List<ExperimentItemResult> results;
  final Map<String, double> aggregateScores;
  final Map<String, dynamic> metadata;

  int get totalItems => results.length;
  int get passedItems => results.where((r) => r.passed).length;
  double get passRate => totalItems > 0 ? passedItems / totalItems : 0;
  int get totalDurationMs => endTime.difference(startTime).inMilliseconds;

  ExperimentResult({
    String? id,
    required this.name,
    required this.datasetId,
    required this.startTime,
    required this.endTime,
    required this.results,
    required this.aggregateScores,
    this.metadata = const {},
  }) : id = id ?? const Uuid().v4();

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'dataset_id': datasetId,
    'start_time': startTime.toIso8601String(),
    'end_time': endTime.toIso8601String(),
    'total_duration_ms': totalDurationMs,
    'total_items': totalItems,
    'passed_items': passedItems,
    'pass_rate': passRate,
    'aggregate_scores': aggregateScores,
    'metadata': metadata,
    'results': results.map((r) => r.toJson()).toList(),
  };

  /// Pretty-print the experiment results.
  String summary() {
    final buf = StringBuffer();
    buf.writeln('═══ Experiment: $name ═══');
    buf.writeln('Dataset: $datasetId | Items: $totalItems | Duration: ${totalDurationMs}ms');
    buf.writeln('Pass Rate: ${(passRate * 100).toStringAsFixed(1)}% ($passedItems/$totalItems)');
    buf.writeln('');
    buf.writeln('Aggregate Scores:');
    for (final entry in aggregateScores.entries) {
      buf.writeln('  ${entry.key}: ${entry.value.toStringAsFixed(3)}');
    }
    return buf.toString();
  }
}

/// Result for a single dataset item in an experiment.
class ExperimentItemResult {
  final String itemId;
  final Map<String, dynamic> input;
  final String output;
  final String? expectedOutput;
  final List<EvaluatorResult> scores;
  final int durationMs;
  final String? error;

  bool get passed => error == null && scores.every((s) => s.passed);

  ExperimentItemResult({
    required this.itemId,
    required this.input,
    required this.output,
    this.expectedOutput,
    required this.scores,
    required this.durationMs,
    this.error,
  });

  Map<String, dynamic> toJson() => {
    'item_id': itemId,
    'input': input,
    'output': output,
    'expected_output': expectedOutput,
    'scores': scores.map((s) => s.toJson()).toList(),
    'duration_ms': durationMs,
    'error': error,
    'passed': passed,
  };
}

/// Runs experiments: executes a task on dataset items and evaluates results.
class ExperimentRunner {
  final int maxConcurrency;

  ExperimentRunner({this.maxConcurrency = 5});

  /// Run an experiment with a task function and evaluators.
  Future<ExperimentResult> run({
    required String name,
    required Dataset dataset,
    required ExperimentTask task,
    required List<Evaluator> evaluators,
    Map<String, dynamic>? metadata,
  }) async {
    final startTime = DateTime.now();
    final results = <ExperimentItemResult>[];

    // Process items with concurrency limit
    final items = dataset.items;
    for (var i = 0; i < items.length; i += maxConcurrency) {
      final batch = items.skip(i).take(maxConcurrency);
      final batchResults = await Future.wait(
        batch.map((item) => _processItem(item, task, evaluators)),
      );
      results.addAll(batchResults);
    }

    final endTime = DateTime.now();

    // Aggregate scores
    final aggregateScores = _aggregateScores(results);

    final result = ExperimentResult(
      name: name,
      datasetId: dataset.id,
      startTime: startTime,
      endTime: endTime,
      results: results,
      aggregateScores: aggregateScores,
      metadata: metadata ?? {},
    );

    return result;
  }

  Future<ExperimentItemResult> _processItem(
    DatasetItem item,
    ExperimentTask task,
    List<Evaluator> evaluators,
  ) async {
    final stopwatch = Stopwatch()..start();
    String output = '';
    String? error;

    try {
      output = await task(item.input);
    } catch (e) {
      error = e.toString();
    }

    final scores = <EvaluatorResult>[];
    if (error == null) {
      for (final evaluator in evaluators) {
        try {
          final expectedStr = item.expectedOutput?.toString();
          final result = await evaluator.evaluate(
            input: item.input.toString(),
            output: output,
            expectedOutput: expectedStr,
            metadata: item.metadata,
          );
          scores.add(result);
        } catch (e) {
          scores.add(EvaluatorResult(
            key: evaluator.name,
            score: 0.0,
            comment: 'Evaluator error: $e',
          ));
        }
      }
    }

    stopwatch.stop();

    return ExperimentItemResult(
      itemId: item.id,
      input: item.input,
      output: output,
      expectedOutput: item.expectedOutput?.toString(),
      scores: scores,
      durationMs: stopwatch.elapsedMilliseconds,
      error: error,
    );
  }

  Map<String, double> _aggregateScores(List<ExperimentItemResult> results) {
    final scoreMap = <String, List<double>>{};

    for (final result in results) {
      for (final score in result.scores) {
        scoreMap.putIfAbsent(score.key, () => []).add(score.score);
      }
    }

    return scoreMap.map((key, values) {
      final avg = values.reduce((a, b) => a + b) / values.length;
      return MapEntry(key, avg);
    });
  }
}
