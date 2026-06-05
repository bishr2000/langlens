import 'chain.dart';

/// Executes a sequence of chains, passing output from each step as input to the next.
class SequentialChain extends Chain {
  @override
  final String name;
  final List<Chain> steps;

  SequentialChain({
    this.name = 'sequential_chain',
    required this.steps,
  });

  @override
  Future<Map<String, dynamic>> invoke(Map<String, dynamic> input) async {
    var current = Map<String, dynamic>.from(input);

    for (final step in steps) {
      final result = await step.invoke(current);
      current = {...current, ...result};
    }

    return current;
  }
}
