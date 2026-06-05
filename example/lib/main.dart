// ignore_for_file: avoid_print

import 'package:langlens/langlens.dart';

/// Complete example demonstrating **every** feature of the LangLens SDK.
///
/// Run with:
///   cd example && dart run lib/main.dart
///
/// Most sections work without API keys — only section 3 (live LLM
/// completion) requires a valid key and will be skipped gracefully
/// if one is not set.
void main() async {
  // ─────────────────────────────────────────────────────────────
  //  1. Initialize the client with configuration
  // ─────────────────────────────────────────────────────────────
  print('═══ 1. Client Initialization ═══');

  final client = LangLensClient(
    config: const LangLensConfig(
      enableTracing: true,
      enableCostTracking: true,
      storage: MemoryStorage(), // Use FileStorage for persistence (see §14)
      defaultTags: ['example', 'demo'],
    ),
  );
  print('Client created with in-memory storage');

  // ─────────────────────────────────────────────────────────────
  //  2. Register LLM providers (cloud + local)
  // ─────────────────────────────────────────────────────────────
  print('\n═══ 2. LLM Provider Registration ═══');

  // Cloud providers — replace with real keys to enable live calls
  client.registerProvider(OpenAIProvider(
    apiKey: 'your-openai-key',
  ));
  client.registerProvider(AnthropicProvider(
    apiKey: 'your-anthropic-key',
  ));
  client.registerProvider(GoogleProvider(
    apiKey: 'your-google-key',
  ));

  // Local provider (Ollama — must be running at localhost:11434)
  client.registerProvider(OllamaProvider(
    baseUrl: 'http://localhost:11434',
  ));

  print('Registered providers: ${client.registeredProviders}');

  // ─────────────────────────────────────────────────────────────
  //  3. Live LLM completion with automatic tracing
  // ─────────────────────────────────────────────────────────────
  print('\n═══ 3. Live LLM Completion ═══');
  try {
    final response = await client.complete(
      provider: 'openai',
      model: 'gpt-4o-mini',
      messages: [
        const ChatMessage.system('You are a helpful assistant.'),
        const ChatMessage.user('What is Flutter?'),
      ],
      temperature: 0.7,
      maxTokens: 200,
    );

    print('Response: ${response.message.content}');
    print('Tokens: ${response.totalTokens} '
        '(${response.promptTokens} prompt + ${response.completionTokens} completion)');
    print('Cost: \$${response.costUsd?.toStringAsFixed(6)}');
    print('Latency: ${response.latencyMs}ms');
  } catch (e) {
    print('Skipped (no API key configured): $e');
  }

  // ─────────────────────────────────────────────────────────────
  //  4. Prompt templates (simple, chat, and partial)
  // ─────────────────────────────────────────────────────────────
  print('\n═══ 4. Prompt Templates ═══');

  // Simple template with variable extraction
  final template = PromptTemplate(
    'Summarize the following text in {language}:\n\n{text}',
  );
  print('Variables: ${template.inputVariables}');
  print('Formatted: ${template.format({
    'language': 'Spanish',
    'text': 'Flutter is a UI toolkit...',
  })}');

  // Partial application — pre-fill some variables
  final spanishTemplate = template.partial({'language': 'Spanish'});
  print('Partial vars: ${spanishTemplate.inputVariables}'); // [text]
  print('Partial formatted: ${spanishTemplate.format({
    'text': 'Dart is a client-optimized language.',
  })}');

  // Chat prompt template — multi-message prompts
  final chatTemplate = PromptTemplate.chat([
    const MessageTemplate.system('You are a {role} expert.'),
    const MessageTemplate.user('Explain {topic} in simple terms.'),
  ]);
  print('Chat variables: ${chatTemplate.inputVariables}');
  final chatMessages = chatTemplate.format({
    'role': 'Flutter',
    'topic': 'state management',
  });
  print('Chat messages: $chatMessages');

  // ─────────────────────────────────────────────────────────────
  //  5. Manual tracing with hierarchical spans
  // ─────────────────────────────────────────────────────────────
  print('\n═══ 5. Manual Tracing ═══');

  final trace = client.createTrace(
    name: 'multi-step-flow',
    sessionId: 'session-1',
    input: {'query': 'Explain quantum computing'},
  );

  // Parent span: router decision
  final routerSpan = trace.startSpan(
    name: 'router',
    type: SpanType.chain,
    input: {'query': 'Explain quantum computing'},
  );
  routerSpan.end(output: {'intent': 'research'});

  // Child span: LLM generation (nested under router)
  final llmSpan = trace.startSpan(
    name: 'openai/gpt-4o-mini',
    type: SpanType.generation,
    input: {'prompt': 'Explain quantum computing'},
    parentSpanId: routerSpan.id,
  );
  llmSpan.end(
    output: {'content': 'Quantum computing uses qubits...'},
    model: 'gpt-4o-mini',
    promptTokens: 50,
    completionTokens: 150,
    costUsd: 0.00012,
  );

  // Child span: retrieval step (nested under router)
  final retrievalSpan = trace.startSpan(
    name: 'vector-search',
    type: SpanType.retrieval,
    input: {'query': 'quantum computing basics'},
    parentSpanId: routerSpan.id,
  );
  retrievalSpan.end(output: {'docs': ['doc1', 'doc2']});

  await client.endTrace(trace, output: {'answer': 'Quantum computing uses qubits...'});

  print('Trace ID : ${trace.id}');
  print('Spans    : ${trace.spans.length}');
  print('Duration : ${trace.durationMs}ms');
  print('Tokens   : ${trace.totalTokens}');
  print('Cost     : \$${trace.totalCostUsd?.toStringAsFixed(5)}');
  print('Status   : ${trace.status}');

  // ─────────────────────────────────────────────────────────────
  //  6. Sessions — group related traces
  // ─────────────────────────────────────────────────────────────
  print('\n═══ 6. Sessions ═══');

  final session = Session(name: 'demo-session', metadata: {'user': 'alice'});
  session.addTrace(trace.id);
  print('Session: ${session.name} — traces: ${session.traceIds.length}');

  // ─────────────────────────────────────────────────────────────
  //  7. Heuristic evaluators (no LLM required)
  // ─────────────────────────────────────────────────────────────
  print('\n═══ 7. Heuristic Evaluators ═══');

  // 7a. Keyword coverage
  final keywordEval = KeywordCoverageEvaluator(
    keywords: ['Flutter', 'Dart', 'widget', 'cross-platform'],
  );
  final keywordResult = await keywordEval.evaluate(
    input: 'What is Flutter?',
    output: 'Flutter is a cross-platform UI framework built with Dart. '
        'Everything in Flutter is a widget.',
  );
  print('Keyword coverage : ${keywordResult.score} — ${keywordResult.comment}');

  // 7b. Length check
  final lengthEval = LengthCheckEvaluator(minWords: 10, maxWords: 500);
  final lengthResult = await lengthEval.evaluate(
    input: 'Explain AI',
    output: 'AI is a branch of computer science focused on creating intelligent machines.',
  );
  print('Length check     : ${lengthResult.score} — ${lengthResult.comment}');

  // 7c. JSON validity with required keys
  final jsonEval = JsonValidityEvaluator(requiredKeys: ['name', 'age']);
  final jsonResult = await jsonEval.evaluate(
    input: 'Format as JSON',
    output: '{"name": "Alice", "age": 30}',
  );
  print('JSON validity    : ${jsonResult.score} — ${jsonResult.comment}');

  // 7d. Contains check (must-contain + must-not-contain)
  final containsEval = ContainsCheckEvaluator(
    mustContain: ['Flutter'],
    mustNotContain: ['error', 'mistake'],
  );
  final containsResult = await containsEval.evaluate(
    input: 'Tell me about Flutter',
    output: 'Flutter is an amazing UI toolkit.',
  );
  print('Contains check   : ${containsResult.score} — ${containsResult.comment}');

  // 7e. Regex match
  final regexEval = RegexMatchEvaluator(
    patterns: [r'\d+', r'Flutter|Dart'],
  );
  final regexResult = await regexEval.evaluate(
    input: 'Stats about Flutter',
    output: 'Flutter has over 160000 GitHub stars.',
  );
  print('Regex match      : ${regexResult.score} — ${regexResult.comment}');

  // 7f. Custom heuristic (arbitrary scoring function)
  final customEval = CustomHeuristicEvaluator(
    name: 'quality_gate',
    scoreFn: (input, output, expected) {
      var score = 0.0;
      if (output.length > 50) score += 0.3;
      if (output.contains('?') || output.endsWith('.')) score += 0.2;
      if (output.split(' ').length > 10) score += 0.5;
      return score;
    },
  );
  final customResult = await customEval.evaluate(
    input: 'Explain something',
    output: 'This is a detailed explanation that covers the topic well.',
  );
  print('Custom heuristic : ${customResult.score}');

  // 7g. Hallucination heuristic (no LLM needed — pattern-based)
  final hallucinationHeuristic = HallucinationHeuristicEvaluator();
  final halluResult = await hallucinationHeuristic.evaluate(
    input: 'Tell me about quantum computing',
    output: 'According to a study published in the Journal of Physics, '
        'approximately 73.2% of quantum computers use superconducting qubits. '
        'It is a well-known fact that quantum supremacy was achieved in 2019.',
  );
  print('Hallucination    : ${halluResult.score.toStringAsFixed(2)} — ${halluResult.comment}');

  // 7h. Medical mention detector
  final medicalEval = MedicalMentionEvaluator(
    extraTerms: ['telehealth'],
  );
  final medicalResult = await medicalEval.evaluate(
    input: 'What is telehealth?',
    output: 'Telehealth provides remote diagnosis and treatment via video calls. '
        'Consult your doctor before changing any prescription or dosage.',
  );
  print('Medical mention  : ${medicalResult.score.toStringAsFixed(2)} — ${medicalResult.comment}');

  // 7i. FunctionEvaluator — inline evaluator from a closure
  final funcEval = FunctionEvaluator(
    name: 'starts_with_capital',
    evaluateFn: ({
      required String input,
      required String output,
      String? expectedOutput,
      Map<String, dynamic>? metadata,
    }) async {
      final starts = output.isNotEmpty && output[0] == output[0].toUpperCase();
      return EvaluatorResult(
        key: 'starts_with_capital',
        score: starts ? 1.0 : 0.0,
        comment: starts ? 'Starts with capital' : 'Does not start with capital',
      );
    },
  );
  final funcResult = await funcEval.evaluate(
    input: 'test',
    output: 'Flutter is great.',
  );
  print('FunctionEval     : ${funcResult.score} — ${funcResult.comment}');

  // ─────────────────────────────────────────────────────────────
  //  8. Datasets & experiments
  // ─────────────────────────────────────────────────────────────
  print('\n═══ 8. Datasets & Experiments ═══');

  final dataset = await client.createDataset(
    name: 'flutter-knowledge',
    description: 'Test dataset for Flutter knowledge evaluation',
  );

  dataset.addItem(
    input: {'query': 'What is Flutter?'},
    expectedOutput: {
      'should_contain': ['UI', 'framework', 'Dart'],
      'intent': 'general',
    },
  );
  dataset.addItem(
    input: {'query': 'How do you create a stateful widget?'},
    expectedOutput: {
      'should_contain': ['StatefulWidget', 'State', 'createState'],
      'intent': 'technical',
    },
  );
  dataset.addItem(
    input: {'query': 'What is the difference between hot reload and hot restart?'},
    expectedOutput: {
      'should_contain': ['state', 'preserved', 'rebuild'],
      'intent': 'technical',
    },
  );

  await client.saveDataset(dataset);
  print('Dataset: ${dataset.name} (${dataset.length} items)');
  print('JSON  : ${dataset.toJson().keys}');

  // Run experiment with a mock task
  final experiment = await client.runExperiment(
    name: 'mock-flutter-test',
    dataset: dataset,
    task: (input) async {
      final query = input['query'] as String;
      if (query.contains('Flutter')) {
        return 'Flutter is a UI framework built with Dart for cross-platform development.';
      } else if (query.contains('stateful')) {
        return 'Create a StatefulWidget by extending StatefulWidget and '
            'creating a State class with createState.';
      }
      return 'Hot reload preserves state while hot restart rebuilds the entire widget tree.';
    },
    evaluators: [
      KeywordCoverageEvaluator(keywords: ['Flutter', 'Dart']),
      LengthCheckEvaluator(minWords: 5),
      ContainsCheckEvaluator(mustNotContain: ['error']),
    ],
  );

  print(experiment.summary());

  // ─────────────────────────────────────────────────────────────
  //  9. Feedback (human + programmatic)
  // ─────────────────────────────────────────────────────────────
  print('\n═══ 9. Feedback ═══');

  // Human feedback — accuracy rating
  await client.createFeedback(
    traceId: trace.id,
    key: FeedbackKeys.accuracy,
    score: 0.9,
    comment: 'Accurate explanation',
    source: FeedbackSource.human,
  );

  // Thumbs up
  await client.createFeedback(
    traceId: trace.id,
    key: FeedbackKeys.thumbsUp,
    score: 1.0,
    source: FeedbackSource.human,
  );

  // Star rating
  await client.createFeedback(
    traceId: trace.id,
    key: FeedbackKeys.starRating,
    score: 0.8,
    comment: '4 out of 5 stars',
    source: FeedbackSource.human,
  );

  // Programmatic feedback from an evaluator
  await client.createFeedback(
    traceId: trace.id,
    key: FeedbackKeys.relevance,
    score: 0.95,
    source: FeedbackSource.programmatic,
  );

  final feedbacks = await client.listFeedback(traceId: trace.id);
  print('Feedbacks for trace: ${feedbacks.length}');
  for (final fb in feedbacks) {
    print('  [${fb.source.name}] ${fb.key}: ${fb.score}'
        '${fb.comment != null ? ' — ${fb.comment}' : ''}');
  }

  // ─────────────────────────────────────────────────────────────
  //  10. Chains — sequential
  // ─────────────────────────────────────────────────────────────
  print('\n═══ 10. Sequential Chain ═══');

  final summarizeStep = FunctionChainStep(
    name: 'summarize',
    fn: (input) async => {
      'summary': 'Summary of: ${input['text'].toString().substring(0, 20)}...',
    },
  );

  final translateStep = FunctionChainStep(
    name: 'translate',
    fn: (input) async => {
      'translated': '[ES] ${input['summary']}',
    },
  );

  final seqChain = SequentialChain(
    name: 'summarize-and-translate',
    steps: [summarizeStep, translateStep],
  );

  final seqResult = await client.runChain(
    seqChain,
    input: {'text': 'Flutter is a great framework for building UIs...'},
  );
  print('Sequential chain: $seqResult');

  // ─────────────────────────────────────────────────────────────
  //  11. Chains — pipe operator
  // ─────────────────────────────────────────────────────────────
  print('\n═══ 11. Pipe Operator ═══');

  final step1 = FunctionChainStep(
    name: 'extract',
    fn: (input) async => {'keyword': input['text'].toString().split(' ').first},
  );
  final step2 = FunctionChainStep(
    name: 'enrich',
    fn: (input) async => {'enriched': '${input['keyword']} (enriched)'},
  );
  final step3 = FunctionChainStep(
    name: 'format',
    fn: (input) async => {'result': '>> ${input['enriched']} <<'},
  );

  // Compose with | operator
  final pipedChain = step1 | step2 | step3;
  final pipedResult = await pipedChain.invoke({'text': 'Flutter is awesome'});
  print('Piped chain (${pipedChain.name}): $pipedResult');

  // ─────────────────────────────────────────────────────────────
  //  12. Chains — router (conditional routing)
  // ─────────────────────────────────────────────────────────────
  print('\n═══ 12. Router Chain ═══');

  final router = RouterChain(
    name: 'intent-router',
    routeFn: (input) async {
      final query = input['query'] as String;
      if (query.contains('code') || query.contains('how')) return 'technical';
      return 'general';
    },
    routes: {
      'technical': FunctionChainStep(
        name: 'tech-handler',
        fn: (input) async => {'answer': 'Technical: ${input['query']}'},
      ),
      'general': FunctionChainStep(
        name: 'general-handler',
        fn: (input) async => {'answer': 'General: ${input['query']}'},
      ),
    },
    defaultChain: FunctionChainStep(
      name: 'fallback',
      fn: (input) async => {'answer': 'Fallback: ${input['query']}'},
    ),
  );

  final routerResult = await client.runChain(
    router,
    input: {'query': 'How do I write code in Flutter?'},
  );
  print('Router result: $routerResult');

  // ─────────────────────────────────────────────────────────────
  //  13. Chains — conditional & retry
  // ─────────────────────────────────────────────────────────────
  print('\n═══ 13. Conditional & Retry Chains ═══');

  // Conditional chain — branches on a predicate
  final conditional = ConditionalChain(
    name: 'length-gate',
    condition: (input) async => (input['text'] as String).length > 20,
    ifTrue: FunctionChainStep(
      name: 'long-text',
      fn: (input) async => {'result': 'Long text detected'},
    ),
    ifFalse: FunctionChainStep(
      name: 'short-text',
      fn: (input) async => {'result': 'Short text detected'},
    ),
  );

  final condResult1 = await conditional.invoke({'text': 'Hi'});
  final condResult2 = await conditional.invoke(
    {'text': 'This is a much longer piece of text for testing'},
  );
  print('Conditional (short): ${condResult1['result']}');
  print('Conditional (long) : ${condResult2['result']}');

  // Retry chain — retries until a quality condition is met
  var attemptCount = 0;
  final retryChain = RetryChain(
    name: 'quality-retry',
    maxRetries: 3,
    chain: FunctionChainStep(
      name: 'generate',
      fn: (input) async {
        attemptCount++;
        // Simulate improving quality with each retry
        final quality = attemptCount * 0.35;
        return {'output': 'Attempt $attemptCount', 'quality_score': quality};
      },
    ),
    shouldRetry: (result) async => (result['quality_score'] as double) < 0.7,
  );

  final retryResult = await retryChain.invoke({'prompt': 'Generate something'});
  print('Retry result: ${retryResult['output']} '
      '(quality: ${retryResult['quality_score']}, '
      'retries: ${retryResult['_total_retries']})');

  // ─────────────────────────────────────────────────────────────
  //  14. Evaluation rules (auto-scoring on every trace)
  // ─────────────────────────────────────────────────────────────
  print('\n═══ 14. Evaluation Rules (Auto-Scoring) ═══');

  client.addEvaluationRule(EvaluationRule(
    name: 'auto-length-check',
    evaluator: LengthCheckEvaluator(minWords: 5, maxWords: 1000),
    target: EvaluationTarget.output,
  ));

  client.addEvaluationRule(EvaluationRule(
    name: 'auto-contains-check',
    evaluator: ContainsCheckEvaluator(
      mustNotContain: ['error', 'undefined'],
    ),
    target: EvaluationTarget.output,
    samplingRate: 0.5, // Only apply to 50% of traces
  ));

  client.addEvaluationRule(EvaluationRule(
    name: 'auto-hallucination',
    evaluator: HallucinationHeuristicEvaluator(),
    target: EvaluationTarget.output,
  ));

  print('Active evaluation rules: ${client.evaluationRules.length}');
  for (final rule in client.evaluationRules) {
    print('  ${rule.name} (sampling: ${(rule.samplingRate * 100).toInt()}%)');
  }

  // ─────────────────────────────────────────────────────────────
  //  15. Tool definitions (for function calling / agents)
  // ─────────────────────────────────────────────────────────────
  print('\n═══ 15. Tools ═══');

  final calculator = LlmTool(
    name: 'calculator',
    description: 'Perform basic math calculations',
    parameters: {
      'type': 'object',
      'properties': {
        'expression': {
          'type': 'string',
          'description': 'Math expression to evaluate',
        },
      },
      'required': ['expression'],
    },
    execute: (args) async => 'Result: ${args['expression']}',
  );

  final weatherTool = LlmTool(
    name: 'get_weather',
    description: 'Get the current weather for a location',
    parameters: {
      'type': 'object',
      'properties': {
        'city': {'type': 'string', 'description': 'City name'},
      },
      'required': ['city'],
    },
    execute: (args) async => 'Sunny, 25°C in ${args['city']}',
  );

  final toolkit = ToolKit([calculator, weatherTool]);
  print('Tools: ${toolkit.tools.map((t) => t.name).toList()}');
  print('OpenAI format   : ${toolkit.toOpenAIFormat()}');
  print('Anthropic format: ${toolkit.toAnthropicFormat()}');

  // Execute a tool by name
  final tool = toolkit.getByName('get_weather');
  if (tool != null) {
    final toolResult = await tool.execute({'city': 'London'});
    print('Tool execution  : $toolResult');
  }

  // ─────────────────────────────────────────────────────────────
  //  16. Storage options
  // ─────────────────────────────────────────────────────────────
  print('\n═══ 16. Storage Options ═══');

  // In-memory (default — great for testing)
  print('Current: MemoryStorage');

  // File-based (persistent — uncomment to use)
  // final fileClient = LangLensClient(
  //   config: LangLensConfig(
  //     storage: FileStorage(directory: './langlens_data'),
  //   ),
  // );

  // Custom storage (implement LangLensStorage)
  // class MyCloudStorage extends LangLensStorage { ... }

  print('Available: MemoryStorage, FileStorage, or custom LangLensStorage');

  // ─────────────────────────────────────────────────────────────
  //  17. Runs — higher-level execution tracking
  // ─────────────────────────────────────────────────────────────
  print('\n═══ 17. Runs ═══');

  final run = Run(
    name: 'qa-pipeline',
    type: RunType.chain,
    traceId: trace.id,
    input: {'question': 'What is Dart?'},
    tags: ['qa', 'demo'],
  );
  run.totalTokens = 200;
  run.totalCostUsd = 0.001;
  run.end(output: {'answer': 'Dart is a client-optimized language.'});

  print('Run: ${run.name} (${run.status}) — ${run.latencyMs}ms');
  print('Run JSON keys: ${run.toJson().keys}');

  // ─────────────────────────────────────────────────────────────
  //  18. Storage statistics
  // ─────────────────────────────────────────────────────────────
  print('\n═══ 18. Storage Statistics ═══');
  final stats = await client.getStats();
  print('Stats: $stats');

  // ─────────────────────────────────────────────────────────────
  //  Cleanup
  // ─────────────────────────────────────────────────────────────
  await client.dispose();
  print('\n✓ All features demonstrated successfully!');
}
