import 'config.dart';
import 'exceptions.dart';
import '../llm/llm_provider.dart';
import '../llm/chat_message.dart';
import '../llm/llm_response.dart';
import '../tracing/trace.dart';
import '../tracing/span.dart';
import '../tracing/tracer.dart';
import '../tracing/session.dart';
import '../evaluators/evaluator.dart';
import '../evaluators/evaluator_result.dart';
import '../evaluators/evaluation_rule.dart';
import '../datasets/dataset.dart';
import '../datasets/experiment.dart';
import '../feedback/feedback.dart';
import '../chains/chain.dart';

/// Main entry point for the LangLens SDK.
///
/// ```dart
/// final client = LangLensClient(
///   config: LangLensConfig(enableTracing: true),
/// );
///
/// // Register providers
/// client.registerProvider(OpenAIProvider(apiKey: 'sk-...'));
/// client.registerProvider(OllamaProvider());
///
/// // Make LLM calls with automatic tracing
/// final response = await client.complete(
///   provider: 'openai',
///   model: 'gpt-4o-mini',
///   messages: [ChatMessage.user('Hello!')],
/// );
///
/// // Run evaluations
/// final result = await client.evaluate(
///   evaluators: [CorrectnessEvaluator(...)],
///   input: 'What is 2+2?',
///   output: '4',
/// );
/// ```
class LangLensClient {
  final LangLensConfig config;
  final Map<String, LlmProvider> _providers = {};
  final Map<String, Session> _sessions = {};
  final List<EvaluationRule> _evaluationRules = [];
  late final Tracer _tracer;
  late final ExperimentRunner _experimentRunner;

  LangLensClient({LangLensConfig? config})
      : config = config ?? const LangLensConfig() {
    _tracer = Tracer(
      storage: this.config.storage,
      enabled: this.config.enableTracing,
      defaultMetadata: this.config.defaultMetadata,
      defaultTags: this.config.defaultTags,
    );
    _experimentRunner = ExperimentRunner(
      maxConcurrency: this.config.maxConcurrency,
    );
  }

  // ═══════════════════════════════════════════════════════════════
  //  Provider Management
  // ═══════════════════════════════════════════════════════════════

  /// Register an LLM provider.
  void registerProvider(LlmProvider provider) {
    _providers[provider.name] = provider;
  }

  /// Get a registered provider by name.
  LlmProvider getProvider(String name) {
    final provider = _providers[name];
    if (provider == null) throw ProviderNotFoundException(name);
    return provider;
  }

  /// List all registered providers.
  List<String> get registeredProviders => _providers.keys.toList();

  /// Check health of all providers.
  Future<Map<String, bool>> healthCheck() async {
    final results = <String, bool>{};
    for (final entry in _providers.entries) {
      results[entry.key] = await entry.value.healthCheck();
    }
    return results;
  }

  // ═══════════════════════════════════════════════════════════════
  //  LLM Completion
  // ═══════════════════════════════════════════════════════════════

  /// Send a completion request to an LLM provider with automatic tracing.
  Future<LlmResponse> complete({
    required String provider,
    required String model,
    required List<ChatMessage> messages,
    double temperature = 0.7,
    int? maxTokens,
    double? topP,
    List<String>? stop,
    List<Map<String, dynamic>>? tools,
    Map<String, dynamic>? responseFormat,
    String? traceId,
    String? sessionId,
    Map<String, dynamic>? metadata,
    Map<String, dynamic>? extra,
  }) async {
    final llmProvider = getProvider(provider);

    // Create trace/span if tracing is enabled
    Trace? trace;
    Span? span;
    if (config.enableTracing) {
      trace = traceId != null
          ? (await _tracer.getTrace(traceId))
          : _tracer.startTrace(
              name: 'llm-completion',
              sessionId: sessionId,
              input: {
                'model': model,
                'messages': messages.map((m) => m.toJson()).toList(),
              },
              metadata: metadata,
            );
      span = trace?.startSpan(
        name: '$provider/$model',
        type: SpanType.generation,
        input: {'messages': messages.map((m) => m.toJson()).toList()},
      );
    }

    try {
      final response = await llmProvider.complete(
        messages: messages,
        model: model,
        temperature: temperature,
        maxTokens: maxTokens,
        topP: topP,
        stop: stop,
        tools: tools,
        responseFormat: responseFormat,
        extra: extra,
      );

      // End span with success
      span?.end(
        output: {'content': response.message.content},
        model: model,
        promptTokens: response.promptTokens,
        completionTokens: response.completionTokens,
        costUsd: response.costUsd,
        finishReason: response.finishReason,
      );

      // End trace if we created one
      if (trace != null && traceId == null) {
        await _tracer.endTrace(
          trace,
          output: {'content': response.message.content},
        );
      }

      // Run evaluation rules
      await _applyEvaluationRules(
        input: messages.last.content,
        output: response.message.content,
        traceId: trace?.id,
      );

      return response;
    } catch (e) {
      span?.end(error: e.toString());
      if (trace != null && traceId == null) {
        await _tracer.endTrace(trace, error: e.toString());
      }
      rethrow;
    }
  }

  /// Stream a completion response.
  Stream<LlmStreamChunk> stream({
    required String provider,
    required String model,
    required List<ChatMessage> messages,
    double temperature = 0.7,
    int? maxTokens,
    Map<String, dynamic>? extra,
  }) {
    final llmProvider = getProvider(provider);
    return llmProvider.stream(
      messages: messages,
      model: model,
      temperature: temperature,
      maxTokens: maxTokens,
      extra: extra,
    );
  }

  // ═══════════════════════════════════════════════════════════════
  //  Tracing
  // ═══════════════════════════════════════════════════════════════

  /// Create a new trace.
  Trace createTrace({
    required String name,
    String? sessionId,
    Map<String, dynamic> input = const {},
    Map<String, dynamic>? metadata,
    List<String>? tags,
  }) {
    final trace = _tracer.startTrace(
      name: name,
      sessionId: sessionId,
      input: input,
      metadata: metadata,
      tags: tags,
    );

    if (sessionId != null) {
      _sessions.putIfAbsent(sessionId, () => Session(id: sessionId));
      _sessions[sessionId]!.addTrace(trace.id);
    }

    return trace;
  }

  /// End and persist a trace.
  Future<void> endTrace(
    Trace trace, {
    Map<String, dynamic>? output,
    String? error,
  }) {
    return _tracer.endTrace(trace, output: output, error: error);
  }

  /// Get a trace by ID.
  Future<Trace?> getTrace(String id) => _tracer.getTrace(id);

  /// List traces.
  Future<List<Trace>> listTraces({
    String? sessionId,
    int limit = 100,
    int offset = 0,
  }) {
    return _tracer.listTraces(
      sessionId: sessionId,
      limit: limit,
      offset: offset,
    );
  }

  /// Delete a trace.
  Future<void> deleteTrace(String id) => _tracer.deleteTrace(id);

  // ═══════════════════════════════════════════════════════════════
  //  Evaluators
  // ═══════════════════════════════════════════════════════════════

  /// Run evaluators on input/output pair.
  Future<List<EvaluatorResult>> evaluate({
    required List<Evaluator> evaluators,
    required String input,
    required String output,
    String? expectedOutput,
    Map<String, dynamic>? metadata,
  }) async {
    final results = <EvaluatorResult>[];

    for (final evaluator in evaluators) {
      try {
        final result = await evaluator.evaluate(
          input: input,
          output: output,
          expectedOutput: expectedOutput,
          metadata: metadata,
        );
        results.add(result);
      } catch (e) {
        results.add(EvaluatorResult(
          key: evaluator.name,
          score: 0.0,
          comment: 'Evaluator error: $e',
        ));
      }
    }

    return results;
  }

  /// Add an auto-scoring evaluation rule.
  void addEvaluationRule(EvaluationRule rule) {
    _evaluationRules.add(rule);
  }

  /// Remove an evaluation rule.
  void removeEvaluationRule(String ruleId) {
    _evaluationRules.removeWhere((r) => r.id == ruleId);
  }

  /// List all evaluation rules.
  List<EvaluationRule> get evaluationRules =>
      List.unmodifiable(_evaluationRules);

  Future<void> _applyEvaluationRules({
    required String input,
    required String output,
    String? traceId,
  }) async {
    for (final rule in _evaluationRules) {
      if (rule.shouldApply()) {
        try {
          String evalInput = '';
          switch (rule.target) {
            case EvaluationTarget.input:
              evalInput = input;
              break;
            case EvaluationTarget.output:
              evalInput = output;
              break;
            case EvaluationTarget.inputAndOutput:
              evalInput = input;
              break;
          }

          final result = await rule.evaluator.evaluate(
            input: evalInput,
            output: output,
          );

          if (traceId != null) {
            await createFeedback(
              traceId: traceId,
              key: rule.evaluator.name,
              score: result.score,
              comment: result.comment,
              source: FeedbackSource.programmatic,
            );
          }
        } catch (_) {
          // Don't fail the main request for eval rule errors
        }
      }
    }
  }

  // ═══════════════════════════════════════════════════════════════
  //  Datasets
  // ═══════════════════════════════════════════════════════════════

  /// Create a new dataset.
  Future<Dataset> createDataset({
    required String name,
    String? description,
  }) async {
    final dataset = Dataset(name: name, description: description);
    await config.storage.saveDataset(dataset);
    return dataset;
  }

  /// Get a dataset by name.
  Future<Dataset?> getDataset(String name) {
    return config.storage.getDatasetByName(name);
  }

  /// List all datasets.
  Future<List<Dataset>> listDatasets() {
    return config.storage.listDatasets();
  }

  /// Save (update) a dataset.
  Future<void> saveDataset(Dataset dataset) {
    return config.storage.saveDataset(dataset);
  }

  /// Delete a dataset.
  Future<void> deleteDataset(String id) {
    return config.storage.deleteDataset(id);
  }

  // ═══════════════════════════════════════════════════════════════
  //  Experiments
  // ═══════════════════════════════════════════════════════════════

  /// Run an experiment on a dataset.
  Future<ExperimentResult> runExperiment({
    required String name,
    required Dataset dataset,
    required ExperimentTask task,
    required List<Evaluator> evaluators,
    Map<String, dynamic>? metadata,
  }) async {
    final result = await _experimentRunner.run(
      name: name,
      dataset: dataset,
      task: task,
      evaluators: evaluators,
      metadata: metadata,
    );

    await config.storage.saveExperiment(result);
    return result;
  }

  /// List experiments, optionally filtered by dataset.
  Future<List<ExperimentResult>> listExperiments({String? datasetId}) {
    return config.storage.listExperiments(datasetId: datasetId);
  }

  // ═══════════════════════════════════════════════════════════════
  //  Feedback
  // ═══════════════════════════════════════════════════════════════

  /// Create feedback for a trace.
  Future<Feedback> createFeedback({
    required String traceId,
    String? runId,
    required String key,
    required double score,
    String? comment,
    FeedbackSource source = FeedbackSource.programmatic,
    Map<String, dynamic>? metadata,
  }) async {
    final feedback = Feedback(
      traceId: traceId,
      runId: runId,
      key: key,
      score: score,
      comment: comment,
      source: source,
      metadata: metadata ?? {},
    );
    await config.storage.saveFeedback(feedback);
    return feedback;
  }

  /// List feedback for a trace.
  Future<List<Feedback>> listFeedback({String? traceId, String? runId}) {
    return config.storage.listFeedback(traceId: traceId, runId: runId);
  }

  // ═══════════════════════════════════════════════════════════════
  //  Chains
  // ═══════════════════════════════════════════════════════════════

  /// Run a chain with automatic tracing.
  Future<Map<String, dynamic>> runChain(
    Chain chain, {
    required Map<String, dynamic> input,
    String? sessionId,
    Map<String, dynamic>? metadata,
  }) async {
    Trace? trace;
    if (config.enableTracing) {
      trace = createTrace(
        name: chain.name,
        sessionId: sessionId,
        input: input,
        metadata: metadata,
      );
    }

    try {
      final result = await chain.invoke(input);

      if (trace != null) {
        await endTrace(trace, output: result);
      }

      return result;
    } catch (e) {
      if (trace != null) {
        await endTrace(trace, error: e.toString());
      }
      rethrow;
    }
  }

  // ═══════════════════════════════════════════════════════════════
  //  Utility
  // ═══════════════════════════════════════════════════════════════

  /// Flush any pending data to storage.
  Future<void> flush() async {
    for (final trace in _tracer.activeTraces) {
      await config.storage.saveTrace(trace);
    }
  }

  /// Get storage statistics.
  Future<Map<String, int>> getStats() {
    return config.storage.getStats();
  }

  /// Clear all stored data.
  Future<void> clearAll() {
    return config.storage.clear();
  }

  /// Dispose the client and clean up resources.
  Future<void> dispose() async {
    await flush();
    _providers.clear();
    _sessions.clear();
    _evaluationRules.clear();
  }
}
