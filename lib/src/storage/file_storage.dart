import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;

import '../tracing/trace.dart';
import '../datasets/dataset.dart';
import '../datasets/experiment.dart';
import '../feedback/feedback.dart';
import 'storage.dart';

/// File-based JSON storage backend.
///
/// Persists data as JSON files in the specified directory.
class FileStorage extends LangLensStorage {
  final String directory;

  const FileStorage({required this.directory});

  String get _tracesDir => p.join(directory, 'traces');
  String get _datasetsDir => p.join(directory, 'datasets');
  String get _experimentsDir => p.join(directory, 'experiments');
  String get _feedbackFile => p.join(directory, 'feedback.json');

  Future<void> _ensureDir(String dir) async {
    final d = Directory(dir);
    if (!await d.exists()) {
      await d.create(recursive: true);
    }
  }

  // ── Traces ──

  @override
  Future<void> saveTrace(Trace trace) async {
    await _ensureDir(_tracesDir);
    final file = File(p.join(_tracesDir, '${trace.id}.json'));
    await file.writeAsString(jsonEncode(trace.toJson()));
  }

  @override
  Future<Trace?> getTrace(String id) async {
    final file = File(p.join(_tracesDir, '$id.json'));
    if (!await file.exists()) return null;
    final data = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    return Trace.fromJson(data);
  }

  @override
  Future<List<Trace>> listTraces({
    String? sessionId,
    int limit = 100,
    int offset = 0,
  }) async {
    await _ensureDir(_tracesDir);
    final dir = Directory(_tracesDir);
    final traces = <Trace>[];

    await for (final entity in dir.list()) {
      if (entity is File && entity.path.endsWith('.json')) {
        try {
          final data = jsonDecode(await entity.readAsString()) as Map<String, dynamic>;
          final trace = Trace.fromJson(data);
          if (sessionId == null || trace.sessionId == sessionId) {
            traces.add(trace);
          }
        } catch (_) {
          // Skip corrupt files
        }
      }
    }

    traces.sort((a, b) => b.startTime.compareTo(a.startTime));
    return traces.skip(offset).take(limit).toList();
  }

  @override
  Future<void> deleteTrace(String id) async {
    final file = File(p.join(_tracesDir, '$id.json'));
    if (await file.exists()) await file.delete();
  }

  // ── Datasets ──

  @override
  Future<void> saveDataset(Dataset dataset) async {
    await _ensureDir(_datasetsDir);
    final file = File(p.join(_datasetsDir, '${dataset.id}.json'));
    await file.writeAsString(jsonEncode(dataset.toJson()));
  }

  @override
  Future<Dataset?> getDataset(String id) async {
    final file = File(p.join(_datasetsDir, '$id.json'));
    if (!await file.exists()) return null;
    final data = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    return Dataset.fromJson(data);
  }

  @override
  Future<Dataset?> getDatasetByName(String name) async {
    await _ensureDir(_datasetsDir);
    final dir = Directory(_datasetsDir);

    await for (final entity in dir.list()) {
      if (entity is File && entity.path.endsWith('.json')) {
        try {
          final data = jsonDecode(await entity.readAsString()) as Map<String, dynamic>;
          if (data['name'] == name) {
            return Dataset.fromJson(data);
          }
        } catch (_) {}
      }
    }
    return null;
  }

  @override
  Future<List<Dataset>> listDatasets() async {
    await _ensureDir(_datasetsDir);
    final dir = Directory(_datasetsDir);
    final datasets = <Dataset>[];

    await for (final entity in dir.list()) {
      if (entity is File && entity.path.endsWith('.json')) {
        try {
          final data = jsonDecode(await entity.readAsString()) as Map<String, dynamic>;
          datasets.add(Dataset.fromJson(data));
        } catch (_) {}
      }
    }
    return datasets;
  }

  @override
  Future<void> deleteDataset(String id) async {
    final file = File(p.join(_datasetsDir, '$id.json'));
    if (await file.exists()) await file.delete();
  }

  // ── Experiments ──

  @override
  Future<void> saveExperiment(ExperimentResult experiment) async {
    await _ensureDir(_experimentsDir);
    final file = File(p.join(_experimentsDir, '${experiment.id}.json'));
    await file.writeAsString(jsonEncode(experiment.toJson()));
  }

  @override
  Future<ExperimentResult?> getExperiment(String id) async {
    final file = File(p.join(_experimentsDir, '$id.json'));
    if (!await file.exists()) return null;
    final data = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    return ExperimentResult(
      id: data['id'] as String,
      name: data['name'] as String,
      datasetId: data['dataset_id'] as String,
      startTime: DateTime.parse(data['start_time'] as String),
      endTime: DateTime.parse(data['end_time'] as String),
      results: [],
      aggregateScores: (data['aggregate_scores'] as Map<String, dynamic>)
          .map((k, v) => MapEntry(k, (v as num).toDouble())),
      metadata: data['metadata'] as Map<String, dynamic>? ?? {},
    );
  }

  @override
  Future<List<ExperimentResult>> listExperiments({String? datasetId}) async {
    await _ensureDir(_experimentsDir);
    final dir = Directory(_experimentsDir);
    final experiments = <ExperimentResult>[];

    await for (final entity in dir.list()) {
      if (entity is File && entity.path.endsWith('.json')) {
        try {
          final data = jsonDecode(await entity.readAsString()) as Map<String, dynamic>;
          if (datasetId == null || data['dataset_id'] == datasetId) {
            experiments.add(ExperimentResult(
              id: data['id'] as String,
              name: data['name'] as String,
              datasetId: data['dataset_id'] as String,
              startTime: DateTime.parse(data['start_time'] as String),
              endTime: DateTime.parse(data['end_time'] as String),
              results: [],
              aggregateScores: (data['aggregate_scores'] as Map<String, dynamic>)
                  .map((k, v) => MapEntry(k, (v as num).toDouble())),
            ));
          }
        } catch (_) {}
      }
    }
    return experiments;
  }

  // ── Feedback ──

  @override
  Future<void> saveFeedback(Feedback feedback) async {
    await _ensureDir(directory);
    final feedbacks = await _loadFeedbacks();
    feedbacks.add(feedback);
    await _saveFeedbacks(feedbacks);
  }

  @override
  Future<List<Feedback>> listFeedback({String? traceId, String? runId}) async {
    final feedbacks = await _loadFeedbacks();
    return feedbacks.where((f) {
      if (traceId != null && f.traceId != traceId) return false;
      if (runId != null && f.runId != runId) return false;
      return true;
    }).toList();
  }

  Future<List<Feedback>> _loadFeedbacks() async {
    final file = File(_feedbackFile);
    if (!await file.exists()) return [];
    try {
      final data = jsonDecode(await file.readAsString()) as List;
      return data
          .map((f) => Feedback.fromJson(f as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveFeedbacks(List<Feedback> feedbacks) async {
    final file = File(_feedbackFile);
    await file.writeAsString(
      jsonEncode(feedbacks.map((f) => f.toJson()).toList()),
    );
  }

  // ── Utility ──

  @override
  Future<void> clear() async {
    final dir = Directory(directory);
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
  }

  @override
  Future<Map<String, int>> getStats() async {
    int count(String dir) {
      final d = Directory(dir);
      if (!d.existsSync()) return 0;
      return d.listSync().where((e) => e.path.endsWith('.json')).length;
    }

    return {
      'traces': count(_tracesDir),
      'datasets': count(_datasetsDir),
      'experiments': count(_experimentsDir),
      'feedbacks': (await _loadFeedbacks()).length,
    };
  }
}
