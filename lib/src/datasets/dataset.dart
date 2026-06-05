import 'package:uuid/uuid.dart';
import 'dataset_item.dart';

/// A collection of input/expected-output pairs for evaluation.
class Dataset {
  final String id;
  final String name;
  final String? description;
  final List<DatasetItem> _items;
  final DateTime createdAt;
  DateTime updatedAt;

  List<DatasetItem> get items => List.unmodifiable(_items);
  int get length => _items.length;

  Dataset({
    String? id,
    required this.name,
    this.description,
    List<DatasetItem>? items,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : id = id ?? const Uuid().v4(),
        _items = items ?? [],
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  /// Add an item to the dataset.
  DatasetItem addItem({
    required Map<String, dynamic> input,
    Map<String, dynamic>? expectedOutput,
    Map<String, dynamic>? metadata,
  }) {
    final item = DatasetItem(
      input: input,
      expectedOutput: expectedOutput,
      metadata: metadata ?? {},
    );
    _items.add(item);
    updatedAt = DateTime.now();
    return item;
  }

  /// Add multiple items at once.
  void addItems(List<DatasetItem> items) {
    _items.addAll(items);
    updatedAt = DateTime.now();
  }

  /// Remove an item by ID.
  bool removeItem(String itemId) {
    final removed = _items.length;
    _items.removeWhere((item) => item.id == itemId);
    if (_items.length != removed) {
      updatedAt = DateTime.now();
      return true;
    }
    return false;
  }

  /// Get an item by index.
  DatasetItem operator [](int index) => _items[index];

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'items': _items.map((i) => i.toJson()).toList(),
    'item_count': _items.length,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
  };

  factory Dataset.fromJson(Map<String, dynamic> json) {
    return Dataset(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      items: (json['items'] as List?)
          ?.map((i) => DatasetItem.fromJson(i as Map<String, dynamic>))
          .toList(),
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  @override
  String toString() => 'Dataset($name, ${_items.length} items)';
}
