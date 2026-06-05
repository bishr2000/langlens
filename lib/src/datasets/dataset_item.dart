import 'package:uuid/uuid.dart';

/// A single item in a dataset for evaluation.
class DatasetItem {
  final String id;
  final Map<String, dynamic> input;
  final Map<String, dynamic>? expectedOutput;
  final Map<String, dynamic> metadata;
  final DateTime createdAt;

  DatasetItem({
    String? id,
    required this.input,
    this.expectedOutput,
    this.metadata = const {},
    DateTime? createdAt,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
    'id': id,
    'input': input,
    'expected_output': expectedOutput,
    'metadata': metadata,
    'created_at': createdAt.toIso8601String(),
  };

  factory DatasetItem.fromJson(Map<String, dynamic> json) {
    return DatasetItem(
      id: json['id'] as String,
      input: json['input'] as Map<String, dynamic>,
      expectedOutput: json['expected_output'] as Map<String, dynamic>?,
      metadata: json['metadata'] as Map<String, dynamic>? ?? {},
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}
