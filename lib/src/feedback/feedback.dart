import 'package:uuid/uuid.dart';

/// Feedback attached to a trace or run.
class Feedback {
  final String id;
  final String traceId;
  final String? runId;
  final String key;
  final double score;
  final String? comment;
  final FeedbackSource source;
  final Map<String, dynamic> metadata;
  final DateTime createdAt;

  Feedback({
    String? id,
    required this.traceId,
    this.runId,
    required this.key,
    required this.score,
    this.comment,
    this.source = FeedbackSource.programmatic,
    this.metadata = const {},
    DateTime? createdAt,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
    'id': id,
    'trace_id': traceId,
    'run_id': runId,
    'key': key,
    'score': score,
    'comment': comment,
    'source': source.name,
    'metadata': metadata,
    'created_at': createdAt.toIso8601String(),
  };

  factory Feedback.fromJson(Map<String, dynamic> json) {
    return Feedback(
      id: json['id'] as String,
      traceId: json['trace_id'] as String,
      runId: json['run_id'] as String?,
      key: json['key'] as String,
      score: (json['score'] as num).toDouble(),
      comment: json['comment'] as String?,
      source: FeedbackSource.values.byName(json['source'] as String),
      metadata: json['metadata'] as Map<String, dynamic>? ?? {},
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  @override
  String toString() => 'Feedback($key: $score${comment != null ? ' - $comment' : ''})';
}

/// Source of feedback.
enum FeedbackSource {
  /// Programmatic feedback from evaluators or code.
  programmatic,
  /// Human feedback (thumbs up/down, ratings).
  human,
  /// Feedback from annotations/reviews.
  annotation,
}

/// Predefined feedback types.
class FeedbackKeys {
  static const String accuracy = 'accuracy';
  static const String helpfulness = 'helpfulness';
  static const String relevance = 'relevance';
  static const String toxicity = 'toxicity';
  static const String thumbsUp = 'thumbs_up';
  static const String starRating = 'star_rating';
  static const String correction = 'correction';

  FeedbackKeys._();
}
