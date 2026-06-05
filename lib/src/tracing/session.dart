import 'package:uuid/uuid.dart';

/// Groups related traces into a session.
class Session {
  final String id;
  final String? name;
  final Map<String, dynamic> metadata;
  final DateTime createdAt;
  final List<String> traceIds;

  Session({
    String? id,
    this.name,
    this.metadata = const {},
    DateTime? createdAt,
    List<String>? traceIds,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now(),
        traceIds = traceIds ?? [];

  void addTrace(String traceId) {
    if (!traceIds.contains(traceId)) {
      traceIds.add(traceId);
    }
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'metadata': metadata,
    'created_at': createdAt.toIso8601String(),
    'trace_ids': traceIds,
  };

  factory Session.fromJson(Map<String, dynamic> json) {
    return Session(
      id: json['id'] as String,
      name: json['name'] as String?,
      metadata: json['metadata'] as Map<String, dynamic>? ?? {},
      createdAt: DateTime.parse(json['created_at'] as String),
      traceIds: (json['trace_ids'] as List?)?.cast<String>() ?? [],
    );
  }
}
