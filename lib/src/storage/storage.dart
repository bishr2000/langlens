import '../tracing/trace.dart';
import '../datasets/dataset.dart';
import '../datasets/experiment.dart';
import '../feedback/feedback.dart';

/// Abstract storage backend for the SDK.
///
/// Implement this interface to provide custom storage
/// (e.g., SQLite, cloud API, Hive, etc.).
abstract class LangLensStorage {
  const LangLensStorage();

  // ── Traces ──
  Future<void> saveTrace(Trace trace);
  Future<Trace?> getTrace(String id);
  Future<List<Trace>> listTraces({
    String? sessionId,
    int limit = 100,
    int offset = 0,
  });
  Future<void> deleteTrace(String id);

  // ── Datasets ──
  Future<void> saveDataset(Dataset dataset);
  Future<Dataset?> getDataset(String id);
  Future<Dataset?> getDatasetByName(String name);
  Future<List<Dataset>> listDatasets();
  Future<void> deleteDataset(String id);

  // ── Experiments ──
  Future<void> saveExperiment(ExperimentResult experiment);
  Future<ExperimentResult?> getExperiment(String id);
  Future<List<ExperimentResult>> listExperiments({String? datasetId});

  // ── Feedback ──
  Future<void> saveFeedback(Feedback feedback);
  Future<List<Feedback>> listFeedback({String? traceId, String? runId});

  // ── Utility ──
  Future<void> clear();
  Future<Map<String, int>> getStats();
}
