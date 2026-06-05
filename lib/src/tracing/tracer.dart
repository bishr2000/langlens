import 'trace.dart';
import '../storage/storage.dart';

/// Manages trace lifecycle and persistence.
class Tracer {
  final LangLensStorage _storage;
  final bool enabled;
  final Map<String, dynamic> _defaultMetadata;
  final List<String> _defaultTags;
  final Map<String, Trace> _activeTraces = {};

  Tracer({
    required LangLensStorage storage,
    this.enabled = true,
    Map<String, dynamic> defaultMetadata = const {},
    List<String> defaultTags = const [],
  })  : _storage = storage,
        _defaultMetadata = defaultMetadata,
        _defaultTags = defaultTags;

  /// Create and start a new trace.
  Trace startTrace({
    required String name,
    String? sessionId,
    Map<String, dynamic> input = const {},
    Map<String, dynamic>? metadata,
    List<String>? tags,
  }) {
    if (!enabled) {
      return Trace(name: name, input: input);
    }

    final trace = Trace(
      name: name,
      sessionId: sessionId,
      input: input,
      metadata: {..._defaultMetadata, ...?metadata},
      tags: [..._defaultTags, ...?tags],
    );
    _activeTraces[trace.id] = trace;
    return trace;
  }

  /// End a trace and persist it to storage.
  Future<void> endTrace(
    Trace trace, {
    Map<String, dynamic>? output,
    String? error,
  }) async {
    trace.end(output: output, error: error);
    _activeTraces.remove(trace.id);
    if (enabled) {
      await _storage.saveTrace(trace);
    }
  }

  /// Get all active (running) traces.
  List<Trace> get activeTraces => _activeTraces.values.toList();

  /// Get a trace by ID from storage.
  Future<Trace?> getTrace(String id) async {
    return _activeTraces[id] ?? await _storage.getTrace(id);
  }

  /// List all traces, optionally filtered by session.
  Future<List<Trace>> listTraces({
    String? sessionId,
    int limit = 100,
    int offset = 0,
  }) async {
    return _storage.listTraces(
      sessionId: sessionId,
      limit: limit,
      offset: offset,
    );
  }

  /// Delete a trace.
  Future<void> deleteTrace(String id) async {
    _activeTraces.remove(id);
    await _storage.deleteTrace(id);
  }
}
