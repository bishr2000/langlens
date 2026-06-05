import 'chain.dart';

/// Routes to different chains based on a routing function.
///
/// Similar to LangGraph's conditional edges.
class RouterChain extends Chain {
  @override
  final String name;

  /// Function that determines which route to take.
  final Future<String> Function(Map<String, dynamic> input) routeFn;

  /// Map of route names to chains.
  final Map<String, Chain> routes;

  /// Default chain if no route matches.
  final Chain? defaultChain;

  RouterChain({
    this.name = 'router_chain',
    required this.routeFn,
    required this.routes,
    this.defaultChain,
  });

  @override
  Future<Map<String, dynamic>> invoke(Map<String, dynamic> input) async {
    final route = await routeFn(input);
    final chain = routes[route] ?? defaultChain;

    if (chain == null) {
      throw StateError('No chain found for route "$route" and no default chain set');
    }

    return chain.invoke({...input, '_route': route});
  }
}

/// A chain that conditionally executes based on a predicate.
class ConditionalChain extends Chain {
  @override
  final String name;
  final Future<bool> Function(Map<String, dynamic> input) condition;
  final Chain ifTrue;
  final Chain? ifFalse;

  ConditionalChain({
    this.name = 'conditional_chain',
    required this.condition,
    required this.ifTrue,
    this.ifFalse,
  });

  @override
  Future<Map<String, dynamic>> invoke(Map<String, dynamic> input) async {
    if (await condition(input)) {
      return ifTrue.invoke(input);
    } else if (ifFalse != null) {
      return ifFalse!.invoke(input);
    }
    return input;
  }
}

/// A chain that retries on failure or low quality scores.
class RetryChain extends Chain {
  @override
  final String name;
  final Chain chain;
  final int maxRetries;
  final Future<bool> Function(Map<String, dynamic> result) shouldRetry;

  RetryChain({
    this.name = 'retry_chain',
    required this.chain,
    this.maxRetries = 2,
    required this.shouldRetry,
  });

  @override
  Future<Map<String, dynamic>> invoke(Map<String, dynamic> input) async {
    var result = await chain.invoke(input);
    var retries = 0;

    while (retries < maxRetries && await shouldRetry(result)) {
      retries++;
      result = await chain.invoke({
        ...input,
        '_retry_count': retries,
        '_previous_result': result,
      });
    }

    return {...result, '_total_retries': retries};
  }
}
