import 'package:test/test.dart';
import 'package:langlens/langlens.dart';

void main() {
  group('LangLensClient', () {
    late LangLensClient client;

    setUp(() {
      client = LangLensClient(
        config: const LangLensConfig(
          enableTracing: true,
          storage: MemoryStorage(),
        ),
      );
    });

    tearDown(() async {
      await client.dispose();
    });

    test('registers and retrieves providers', () {
      client.registerProvider(OllamaProvider());
      expect(client.registeredProviders, contains('ollama'));
      expect(client.getProvider('ollama'), isA<OllamaProvider>());
    });

    test('throws on unknown provider', () {
      expect(
        () => client.getProvider('nonexistent'),
        throwsA(isA<ProviderNotFoundException>()),
      );
    });
  });

  group('Tracing', () {
    late LangLensClient client;

    setUp(() {
      client = LangLensClient(
        config: const LangLensConfig(storage: MemoryStorage()),
      );
    });

    tearDown(() async {
      await client.dispose();
    });

    test('creates and ends trace', () async {
      final trace = client.createTrace(
        name: 'test-trace',
        input: {'query': 'hello'},
      );

      expect(trace.name, 'test-trace');
      expect(trace.status, TraceStatus.running);

      await client.endTrace(trace, output: {'answer': 'world'});

      expect(trace.status, TraceStatus.completed);
      expect(trace.output, {'answer': 'world'});
      expect(trace.durationMs, isNotNull);
    });

    test('creates nested spans', () async {
      final trace = client.createTrace(name: 'nested-test');

      final parent = trace.startSpan(
        name: 'parent',
        type: SpanType.chain,
      );
      final child = trace.startSpan(
        name: 'child',
        type: SpanType.generation,
        parentSpanId: parent.id,
      );

      child.end(
        output: {'text': 'generated'},
        model: 'gpt-4o-mini',
        promptTokens: 10,
        completionTokens: 20,
      );
      parent.end(output: {'result': 'done'});

      await client.endTrace(trace);

      expect(trace.spans.length, 2);
      expect(trace.spans[1].parentSpanId, parent.id);
      expect(trace.totalTokens, 30);
    });

    test('persists traces to storage', () async {
      final trace = client.createTrace(
        name: 'persist-test',
        sessionId: 'session-1',
      );
      await client.endTrace(trace);

      final stored = await client.getTrace(trace.id);
      expect(stored, isNotNull);
      expect(stored!.name, 'persist-test');
    });

    test('lists traces by session', () async {
      final t1 = client.createTrace(name: 't1', sessionId: 's1');
      final t2 = client.createTrace(name: 't2', sessionId: 's2');
      final t3 = client.createTrace(name: 't3', sessionId: 's1');

      await client.endTrace(t1);
      await client.endTrace(t2);
      await client.endTrace(t3);

      final s1Traces = await client.listTraces(sessionId: 's1');
      expect(s1Traces.length, 2);
    });
  });

  group('Evaluators - Heuristic', () {
    test('keyword coverage scores correctly', () async {
      final eval = KeywordCoverageEvaluator(
        keywords: ['Flutter', 'Dart', 'widget'],
      );

      final result = await eval.evaluate(
        input: 'What is Flutter?',
        output: 'Flutter is built with Dart.',
      );

      expect(result.key, 'keyword_coverage');
      expect(result.score, closeTo(0.667, 0.01)); // 2/3 found
    });

    test('keyword coverage handles empty keywords', () async {
      final eval = KeywordCoverageEvaluator(keywords: []);
      final result = await eval.evaluate(input: '', output: 'anything');
      expect(result.score, 1.0);
    });

    test('length check validates bounds', () async {
      final eval = LengthCheckEvaluator(minWords: 5, maxWords: 20);

      final tooShort = await eval.evaluate(input: '', output: 'Too short');
      expect(tooShort.score, 0.0);

      final justRight = await eval.evaluate(
        input: '',
        output: 'This sentence has exactly seven words in it.',
      );
      expect(justRight.score, 1.0);
    });

    test('JSON validity validates structure', () async {
      final eval = JsonValidityEvaluator(requiredKeys: ['name']);

      final valid = await eval.evaluate(
        input: '',
        output: '{"name": "Alice"}',
      );
      expect(valid.score, 1.0);

      final invalid = await eval.evaluate(
        input: '',
        output: 'not json',
      );
      expect(invalid.score, 0.0);

      final missingKeys = await eval.evaluate(
        input: '',
        output: '{"age": 30}',
      );
      expect(missingKeys.score, 0.5);
    });

    test('contains check validates presence/absence', () async {
      final eval = ContainsCheckEvaluator(
        mustContain: ['hello'],
        mustNotContain: ['error'],
      );

      final pass = await eval.evaluate(
        input: '',
        output: 'hello world',
      );
      expect(pass.score, 1.0);

      final fail = await eval.evaluate(
        input: '',
        output: 'error occurred',
      );
      expect(fail.score, lessThan(1.0));
    });

    test('regex match evaluates patterns', () async {
      final eval = RegexMatchEvaluator(
        patterns: [r'\d+', r'[A-Z]{3,}'],
      );

      final result = await eval.evaluate(
        input: '',
        output: 'Found 42 items in ABC.',
      );
      expect(result.score, 1.0);
    });

    test('custom heuristic evaluator works', () async {
      final eval = CustomHeuristicEvaluator(
        name: 'test',
        scoreFn: (input, output, expected) =>
            output.length > 10 ? 0.8 : 0.2,
      );

      final result = await eval.evaluate(
        input: '',
        output: 'A sufficiently long output string',
      );
      expect(result.score, 0.8);
    });
  });

  group('Datasets', () {
    late LangLensClient client;

    setUp(() {
      client = LangLensClient(
        config: const LangLensConfig(storage: MemoryStorage()),
      );
    });

    tearDown(() async {
      await client.clearAll();
      await client.dispose();
    });

    test('creates and retrieves dataset', () async {
      final ds = await client.createDataset(
        name: 'test-ds',
        description: 'Test dataset',
      );

      ds.addItem(
        input: {'query': 'What is Dart?'},
        expectedOutput: {'answer': 'A programming language'},
      );

      await client.saveDataset(ds);

      final retrieved = await client.getDataset('test-ds');
      expect(retrieved, isNotNull);
      expect(retrieved!.length, 1);
    });

    test('runs experiment and aggregates scores', () async {
      final ds = await client.createDataset(name: 'exp-ds');
      ds.addItem(input: {'q': 'a'}, expectedOutput: {'a': '1'});
      ds.addItem(input: {'q': 'b'}, expectedOutput: {'a': '2'});

      final result = await client.runExperiment(
        name: 'test-exp',
        dataset: ds,
        task: (input) async => 'Response to ${input['q']}',
        evaluators: [
          LengthCheckEvaluator(minWords: 1),
        ],
      );

      expect(result.totalItems, 2);
      expect(result.aggregateScores, containsPair('length_check', 1.0));
      expect(result.passRate, 1.0);
    });
  });

  group('Feedback', () {
    test('creates and lists feedback', () async {
      final client = LangLensClient(
        config: const LangLensConfig(storage: MemoryStorage()),
      );

      final trace = client.createTrace(name: 'fb-test');
      await client.endTrace(trace);

      await client.createFeedback(
        traceId: trace.id,
        key: 'accuracy',
        score: 0.9,
        comment: 'Good',
      );
      await client.createFeedback(
        traceId: trace.id,
        key: 'thumbs_up',
        score: 1.0,
      );

      final feedbacks = await client.listFeedback(traceId: trace.id);
      expect(feedbacks.length, 2);
      expect(feedbacks.first.score, 0.9);

      await client.dispose();
    });
  });

  group('Chains', () {
    test('sequential chain passes data through', () async {
      final chain = SequentialChain(
        steps: [
          FunctionChainStep(
            name: 'step1',
            fn: (input) async => {'value': (input['x'] as int) * 2},
          ),
          FunctionChainStep(
            name: 'step2',
            fn: (input) async => {'result': (input['value'] as int) + 1},
          ),
        ],
      );

      final result = await chain.invoke({'x': 5});
      expect(result['value'], 10);
      expect(result['result'], 11);
    });

    test('router chain routes correctly', () async {
      final router = RouterChain(
        routeFn: (input) async =>
            input['type'] == 'a' ? 'route_a' : 'route_b',
        routes: {
          'route_a': FunctionChainStep(
            name: 'a',
            fn: (input) async => {'result': 'A'},
          ),
          'route_b': FunctionChainStep(
            name: 'b',
            fn: (input) async => {'result': 'B'},
          ),
        },
      );

      final resultA = await router.invoke({'type': 'a'});
      expect(resultA['result'], 'A');

      final resultB = await router.invoke({'type': 'b'});
      expect(resultB['result'], 'B');
    });

    test('retry chain retries on failure', () async {
      var attempts = 0;
      final retryChain = RetryChain(
        chain: FunctionChainStep(
          name: 'flaky',
          fn: (input) async {
            attempts++;
            return {'score': attempts >= 3 ? 8 : 3};
          },
        ),
        maxRetries: 3,
        shouldRetry: (result) async => (result['score'] as int) < 7,
      );

      final result = await retryChain.invoke({});
      expect(result['score'], 8);
      expect(result['_total_retries'], 2);
    });

    test('pipe operator composes chains', () async {
      final step1 = FunctionChainStep(
        name: 's1',
        fn: (input) async => {'a': 1},
      );
      final step2 = FunctionChainStep(
        name: 's2',
        fn: (input) async => {'b': (input['a'] as int) + 1},
      );

      final piped = step1 | step2;
      final result = await piped.invoke({});
      expect(result['b'], 2);
    });
  });

  group('PromptTemplate', () {
    test('formats variables correctly', () {
      final tmpl = PromptTemplate('Hello {name}, you are {age} years old.');
      final result = tmpl.format({'name': 'Alice', 'age': '30'});
      expect(result, 'Hello Alice, you are 30 years old.');
    });

    test('extracts input variables', () {
      final tmpl = PromptTemplate('Translate {text} to {language}');
      expect(tmpl.inputVariables, ['text', 'language']);
    });

    test('partial application works', () {
      final tmpl = PromptTemplate('Say {greeting} in {language}');
      final partial = tmpl.partial({'language': 'Spanish'});
      expect(partial.inputVariables, ['greeting']);
      expect(partial.format({'greeting': 'hello'}), 'Say hello in Spanish');
    });
  });

  group('Tools', () {
    test('converts to OpenAI format', () {
      final tool = LlmTool(
        name: 'search',
        description: 'Search the web',
        parameters: {
          'type': 'object',
          'properties': {
            'query': {'type': 'string'},
          },
        },
        execute: (args) async => 'results',
      );

      final format = tool.toOpenAIFormat();
      expect(format['type'], 'function');
      expect(format['function']['name'], 'search');
    });

    test('toolkit finds tools by name', () {
      final toolkit = ToolKit([
        LlmTool(
          name: 'calc',
          description: 'Calculator',
          parameters: {},
          execute: (args) async => '42',
        ),
      ]);

      expect(toolkit.getByName('calc'), isNotNull);
      expect(toolkit.getByName('nonexistent'), isNull);
    });
  });

  group('EvaluationRule', () {
    test('applies based on sampling rate', () {
      final alwaysRule = EvaluationRule(
        name: 'always',
        evaluator: LengthCheckEvaluator(minWords: 1),
        samplingRate: 1.0,
      );
      expect(alwaysRule.shouldApply(), true);

      final disabledRule = EvaluationRule(
        name: 'disabled',
        evaluator: LengthCheckEvaluator(minWords: 1),
        enabled: false,
      );
      expect(disabledRule.shouldApply(), false);
    });
  });

  group('Span', () {
    test('creates child spans', () {
      final parent = Span(traceId: 'trace-1', name: 'parent');
      final child = parent.startChild(
        name: 'child',
        type: SpanType.generation,
      );

      expect(child.parentSpanId, parent.id);
      expect(child.traceId, 'trace-1');
    });

    test('serializes to/from JSON', () {
      final span = Span(
        traceId: 'trace-1',
        name: 'test-span',
        type: SpanType.generation,
        model: 'gpt-4o-mini',
        promptTokens: 10,
        completionTokens: 20,
      );
      span.end(output: {'text': 'hello'});

      final json = span.toJson();
      final restored = Span.fromJson(json);

      expect(restored.name, 'test-span');
      expect(restored.model, 'gpt-4o-mini');
      expect(restored.totalTokens, 30);
      expect(restored.status, SpanStatus.completed);
    });
  });
}
