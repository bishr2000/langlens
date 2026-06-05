import '../tracing/trace.dart';
import '../datasets/dataset.dart';
import '../datasets/experiment.dart';
import '../feedback/feedback.dart';
import 'storage.dart';

/// In-memory storage backend (useful for testing and short-lived sessions).
class MemoryStorage extends LangLensStorage {
  // Use singleton for mutable state while keeping const constructor
  static final _instance = _MemoryStorageData();

  const MemoryStorage();

  @override
  Future<void> saveTrace(Trace trace) async {
    _instance.traces[trace.id] = trace;
  }

  @override
  Future<Trace?> getTrace(String id) async {
    return _instance.traces[id];
  }

  @override
  Future<List<Trace>> listTraces({
    String? sessionId,
    int limit = 100,
    int offset = 0,
  }) async {
    var traces = _instance.traces.values.toList();
    if (sessionId != null) {
      traces = traces.where((t) => t.sessionId == sessionId).toList();
    }
    traces.sort((a, b) => b.startTime.compareTo(a.startTime));
    return traces.skip(offset).take(limit).toList();
  }

  @override
  Future<void> deleteTrace(String id) async {
    _instance.traces.remove(id);
  }

  @override
  Future<void> saveDataset(Dataset dataset) async {
    _instance.datasets[dataset.id] = dataset;
  }

  @override
  Future<Dataset?> getDataset(String id) async {
    return _instance.datasets[id];
  }

  @override
  Future<Dataset?> getDatasetByName(String name) async {
    try {
      return _instance.datasets.values.firstWhere((d) => d.name == name);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<Dataset>> listDatasets() async {
    return _instance.datasets.values.toList();
  }

  @override
  Future<void> deleteDataset(String id) async {
    _instance.datasets.remove(id);
  }

  @override
  Future<void> saveExperiment(ExperimentResult experiment) async {
    _instance.experiments[experiment.id] = experiment;
  }

  @override
  Future<ExperimentResult?> getExperiment(String id) async {
    return _instance.experiments[id];
  }

  @override
  Future<List<ExperimentResult>> listExperiments({String? datasetId}) async {
    var experiments = _instance.experiments.values.toList();
    if (datasetId != null) {
      experiments = experiments.where((e) => e.datasetId == datasetId).toList();
    }
    return experiments;
  }

  @override
  Future<void> saveFeedback(Feedback feedback) async {
    _instance.feedbacks.add(feedback);
  }

  @override
  Future<List<Feedback>> listFeedback({String? traceId, String? runId}) async {
    return _instance.feedbacks.where((f) {
      if (traceId != null && f.traceId != traceId) return false;
      if (runId != null && f.runId != runId) return false;
      return true;
    }).toList();
  }

  @override
  Future<void> clear() async {
    _instance.traces.clear();
    _instance.datasets.clear();
    _instance.experiments.clear();
    _instance.feedbacks.clear();
  }

  @override
  Future<Map<String, int>> getStats() async {
    return {
      'traces': _instance.traces.length,
      'datasets': _instance.datasets.length,
      'experiments': _instance.experiments.length,
      'feedbacks': _instance.feedbacks.length,
    };
  }
}

class _MemoryStorageData {
  final Map<String, Trace> traces = {};
  final Map<String, Dataset> datasets = {};
  final Map<String, ExperimentResult> experiments = {};
  final List<Feedback> feedbacks = [];
}
