import 'package:meta/meta.dart';
import '../storage/storage.dart';
import '../storage/memory_storage.dart';

/// Configuration for the LangLens SDK client.
@immutable
class LangLensConfig {
  /// Optional API key for cloud LLM providers.
  final String? apiKey;

  /// Optional base URL for a self-hosted backend.
  final String? baseUrl;

  /// Whether to enable automatic tracing of LLM calls.
  final bool enableTracing;

  /// Whether to enable automatic cost calculation.
  final bool enableCostTracking;

  /// Maximum number of retries for failed API calls.
  final int maxRetries;

  /// Timeout for HTTP requests in seconds.
  final int timeoutSeconds;

  /// Storage backend for traces, datasets, and experiments.
  final LangLensStorage storage;

  /// Default metadata to attach to all traces.
  final Map<String, dynamic> defaultMetadata;

  /// Default tags to attach to all traces.
  final List<String> defaultTags;

  /// Maximum concurrent evaluations during experiments.
  final int maxConcurrency;

  /// Whether to flush traces synchronously (useful for testing).
  final bool syncFlush;

  const LangLensConfig({
    this.apiKey,
    this.baseUrl,
    this.enableTracing = true,
    this.enableCostTracking = true,
    this.maxRetries = 3,
    this.timeoutSeconds = 30,
    LangLensStorage? storage,
    this.defaultMetadata = const {},
    this.defaultTags = const [],
    this.maxConcurrency = 5,
    this.syncFlush = false,
  }) : storage = storage ?? const MemoryStorage();

  LangLensConfig copyWith({
    String? apiKey,
    String? baseUrl,
    bool? enableTracing,
    bool? enableCostTracking,
    int? maxRetries,
    int? timeoutSeconds,
    LangLensStorage? storage,
    Map<String, dynamic>? defaultMetadata,
    List<String>? defaultTags,
    int? maxConcurrency,
    bool? syncFlush,
  }) {
    return LangLensConfig(
      apiKey: apiKey ?? this.apiKey,
      baseUrl: baseUrl ?? this.baseUrl,
      enableTracing: enableTracing ?? this.enableTracing,
      enableCostTracking: enableCostTracking ?? this.enableCostTracking,
      maxRetries: maxRetries ?? this.maxRetries,
      timeoutSeconds: timeoutSeconds ?? this.timeoutSeconds,
      storage: storage ?? this.storage,
      defaultMetadata: defaultMetadata ?? this.defaultMetadata,
      defaultTags: defaultTags ?? this.defaultTags,
      maxConcurrency: maxConcurrency ?? this.maxConcurrency,
      syncFlush: syncFlush ?? this.syncFlush,
    );
  }
}
