# LangLens — LLM Observability & Evaluation for Flutter/Dart

<p align="center">
  <img src="assets/langlens_architecture.svg" alt="LangLens Architecture" width="100%"/>
</p>

> **Disclaimer:** This is an unofficial, community-maintained Dart SDK. It is not affiliated with or endorsed by LangChain, Inc.

A comprehensive LLM observability & evaluation SDK for Flutter/Dart. Trace LLM calls, run evaluators (heuristic + LLM-as-judge), manage datasets & experiments, and monitor performance — supporting both **local** (Ollama) and **cloud** LLMs (OpenAI, Anthropic, Google Gemini).

## Features

| Category | Features |
|---|---|
| **LLM Providers** | OpenAI, Anthropic Claude, Google Gemini, Ollama (local), Custom providers |
| **Tracing** | Hierarchical traces, nested spans, sessions, cost/token/latency tracking |
| **Evaluators** | 13+ built-in evaluators across heuristic, LLM-as-judge, and safety categories |
| **Datasets** | Create datasets, add items with expected outputs, import/export |
| **Experiments** | Run experiments on datasets, compare evaluator scores, aggregate results |
| **Chains** | Sequential, router, conditional, retry chains with pipe operator `\|` |
| **Feedback** | Programmatic + human feedback, thumbs up/down, star ratings |
| **Storage** | In-memory, file-based JSON, or implement your own backend |

## Installation

Add to your `pubspec.yaml`:

```yaml
dependencies:
  langlens: ^1.0.0
```

## Security — API Keys

> **Warning:** Never commit real API keys to version control. Use environment
> variables or a `.env` file (added to `.gitignore`) to manage secrets.
> Exposing keys in source code can lead to unauthorized usage and financial
> liability.

## Quick Start

```dart
import 'package:langlens/langlens.dart';

void main() async {
  // 1. Create client
  final client = LangLensClient(
    config: LangLensConfig(enableTracing: true),
  );

  // 2. Register providers
  client.registerProvider(OpenAIProvider(apiKey: 'sk-...'));
  client.registerProvider(OllamaProvider()); // localhost:11434

  // 3. Make LLM calls (automatically traced)
  final response = await client.complete(
    provider: 'openai',
    model: 'gpt-4o-mini',
    messages: [ChatMessage.user('What is Flutter?')],
  );
  print(response.message.content);
  print('Tokens: ${response.totalTokens}, Cost: \$${response.costUsd}');

  // 4. Use local LLM
  final localResponse = await client.complete(
    provider: 'ollama',
    model: 'llama3',
    messages: [ChatMessage.user('What is Flutter?')],
  );
}
```

## Evaluators

### Heuristic Evaluators

```dart
// Keyword coverage
final eval = KeywordCoverageEvaluator(keywords: ['Flutter', 'Dart', 'widget']);
final result = await eval.evaluate(
  input: 'What is Flutter?',
  output: 'Flutter is built with Dart and uses widgets.',
);
print('Score: ${result.score}'); // 1.0

// JSON validity
final jsonEval = JsonValidityEvaluator(requiredKeys: ['name', 'age']);

// Length check
final lengthEval = LengthCheckEvaluator(minWords: 10, maxWords: 500);

// Regex match
final regexEval = RegexMatchEvaluator(patterns: [r'\d+', r'[A-Z]']);

// Contains check
final containsEval = ContainsCheckEvaluator(
  mustContain: ['Flutter'],
  mustNotContain: ['error'],
);

// Custom heuristic
final customEval = CustomHeuristicEvaluator(
  name: 'quality',
  scoreFn: (input, output, expected) => output.length > 100 ? 0.9 : 0.3,
);
```

### LLM-as-Judge Evaluators

```dart
final openai = OpenAIProvider(apiKey: 'sk-...');

// Correctness (requires expected output)
final correctnessEval = CorrectnessEvaluator(provider: openai, model: 'gpt-4o-mini');

// Helpfulness
final helpfulnessEval = HelpfulnessEvaluator(provider: openai, model: 'gpt-4o-mini');

// Relevance
final relevanceEval = RelevanceEvaluator(provider: openai, model: 'gpt-4o-mini');

// User satisfaction
final satisfactionEval = UserSatisfactionEvaluator(provider: openai, model: 'gpt-4o-mini');
```

### Safety Evaluators

```dart
// Toxicity detection (score: 1.0 = safe, 0.0 = toxic)
final toxicityEval = ToxicityEvaluator(provider: openai, model: 'gpt-4o-mini');

// Hallucination detection
final hallucinationEval = HallucinationEvaluator(provider: openai, model: 'gpt-4o-mini');

// PII leakage detection
final piiEval = PiiLeakageEvaluator(provider: openai, model: 'gpt-4o-mini');

// Prompt injection detection
final injectionEval = PromptInjectionEvaluator(provider: openai, model: 'gpt-4o-mini');

// Code injection detection
final codeInjEval = CodeInjectionEvaluator(provider: openai, model: 'gpt-4o-mini');

// Bias & fairness detection
final biasEval = BiasFairnessEvaluator(provider: openai, model: 'gpt-4o-mini');
```

## Tracing

```dart
// Automatic tracing (built into client.complete())
final response = await client.complete(...);

// Manual tracing for complex flows
final trace = client.createTrace(
  name: 'my-complex-flow',
  sessionId: 'user-session-123',
  input: {'query': 'What is quantum computing?'},
);

final routerSpan = trace.startSpan(name: 'router', type: SpanType.chain);
routerSpan.end(output: {'intent': 'research'});

final llmSpan = trace.startSpan(
  name: 'gpt-4o-mini',
  type: SpanType.generation,
  parentSpanId: routerSpan.id,
);
llmSpan.end(
  output: {'content': '...'},
  model: 'gpt-4o-mini',
  promptTokens: 50,
  completionTokens: 200,
  costUsd: 0.00015,
);

await client.endTrace(trace, output: {'answer': '...'});
```

## Datasets & Experiments

```dart
// Create dataset
final dataset = await client.createDataset(name: 'my-eval-set');
dataset.addItem(
  input: {'query': 'What is Dart?'},
  expectedOutput: {'should_contain': ['programming', 'language']},
);
await client.saveDataset(dataset);

// Run experiment
final experiment = await client.runExperiment(
  name: 'gpt4o-vs-ollama',
  dataset: dataset,
  task: (input) async {
    final response = await client.complete(
      provider: 'openai',
      model: 'gpt-4o-mini',
      messages: [ChatMessage.user(input['query'] as String)],
    );
    return response.message.content;
  },
  evaluators: [
    KeywordCoverageEvaluator(keywords: ['Dart', 'programming']),
    CorrectnessEvaluator(provider: openai, model: 'gpt-4o-mini'),
    ToxicityEvaluator(provider: openai, model: 'gpt-4o-mini'),
  ],
);

print(experiment.summary());
// ═══ Experiment: gpt4o-vs-ollama ═══
// Pass Rate: 100.0% (5/5)
// Aggregate Scores:
//   keyword_coverage: 0.850
//   correctness: 0.920
//   toxicity: 1.000
```

## Chains

```dart
// Sequential chain
final chain = SequentialChain(steps: [
  FunctionChainStep(
    name: 'summarize',
    fn: (input) async => {'summary': 'Summarized: ${input['text']}'},
  ),
  FunctionChainStep(
    name: 'translate',
    fn: (input) async => {'translated': 'ES: ${input['summary']}'},
  ),
]);
final result = await client.runChain(chain, input: {'text': '...'});

// Router chain (conditional routing)
final router = RouterChain(
  routeFn: (input) async {
    if (input['query'].toString().contains('code')) return 'technical';
    return 'general';
  },
  routes: {
    'technical': technicalChain,
    'general': generalChain,
  },
);

// Retry chain (quality gate pattern)
final retryChain = RetryChain(
  chain: myChain,
  maxRetries: 2,
  shouldRetry: (result) async => (result['quality_score'] as double) < 0.7,
);

// Pipe operator
final piped = step1 | step2 | step3;
```

## Feedback

```dart
await client.createFeedback(
  traceId: trace.id,
  key: FeedbackKeys.accuracy,
  score: 0.95,
  comment: 'Very accurate response',
  source: FeedbackSource.human,
);

// Thumbs up/down
await client.createFeedback(
  traceId: trace.id,
  key: FeedbackKeys.thumbsUp,
  score: 1.0,
);
```

## Auto-Scoring Rules

```dart
// Automatically evaluate every trace
client.addEvaluationRule(EvaluationRule(
  name: 'auto-toxicity',
  evaluator: ToxicityEvaluator(provider: openai, model: 'gpt-4o-mini'),
  target: EvaluationTarget.output,
  samplingRate: 0.5, // Apply to 50% of traces
));
```

## Storage

```dart
// In-memory (default, for testing)
final config = LangLensConfig(storage: MemoryStorage());

// File-based (persistent)
final config = LangLensConfig(
  storage: FileStorage(directory: '/path/to/data'),
);

// Custom storage (implement LangLensStorage)
class MyCloudStorage extends LangLensStorage {
  @override
  Future<void> saveTrace(Trace trace) async { /* ... */ }
  // ... implement all methods
}
```

## Custom LLM Provider

```dart
class MyCustomProvider extends LlmProvider {
  @override
  String get name => 'my-llm';

  @override
  Future<LlmResponse> complete({...}) async {
    // Your implementation
  }

  @override
  Stream<LlmStreamChunk> stream({...}) async* {
    // Your streaming implementation
  }

  @override
  Future<List<String>> listModels() async => ['my-model-v1'];

  @override
  Future<bool> healthCheck() async => true;
}
```

## Running the Full Example

The [`example/`](example/) directory contains a single-file, runnable demo that exercises **every** SDK feature — you can use it as a reference or a starting point for your own project.

### What the example covers

| Section | Feature |
|---|---|
| 1 | Client initialization with `LangLensConfig` |
| 2 | Registering cloud (OpenAI, Anthropic, Google) and local (Ollama) providers |
| 3 | Live LLM completion with automatic tracing |
| 4 | `PromptTemplate`, `PromptTemplate.partial()`, and `ChatPromptTemplate` |
| 5 | Manual tracing with hierarchical spans (`chain`, `generation`, `retrieval`) |
| 6 | `Session` — grouping related traces |
| 7 | All heuristic evaluators: keyword coverage, length check, JSON validity, contains check, regex match, custom heuristic, hallucination heuristic, medical mention, and `FunctionEvaluator` |
| 8 | Datasets & experiments — create items, run a task, aggregate scores |
| 9 | Feedback — human (accuracy, thumbs up, star rating) and programmatic |
| 10 | `SequentialChain` |
| 11 | Pipe operator (`\|`) for composing chains |
| 12 | `RouterChain` with default fallback |
| 13 | `ConditionalChain` and `RetryChain` (quality-gate retry loop) |
| 14 | `EvaluationRule` — auto-scoring on every trace |
| 15 | `LlmTool` and `ToolKit` — OpenAI / Anthropic function-calling formats |
| 16 | Storage options — `MemoryStorage`, `FileStorage`, custom |
| 17 | `Run` — higher-level execution tracking |
| 18 | Storage statistics |

### Prerequisites

- **Dart SDK** ≥ 3.0.0 — [install guide](https://dart.dev/get-dart)
- *(Optional)* **Ollama** running locally for the local-LLM sections
- *(Optional)* API keys for OpenAI / Anthropic / Google if you want live completions

### Steps

```bash
# 1. Clone the repository
git clone https://github.com/bishr2000/langlens.git
cd langlens

# 2. Install dependencies
dart pub get

# 3. (Optional) Set API keys — the example skips live calls gracefully when unset
#    Edit example/lib/main.dart and replace 'your-openai-key' etc.

# 4. Run the example
cd example
dart pub get
dart run lib/main.dart
```

All sections except §3 (live LLM completion) run without any API keys and produce immediate console output so you can explore every feature locally.

## Author

**Bisher Alalwani** — [GitHub](https://github.com/bishr2000)

## License

MIT License © Bisher Alalwani — see [LICENSE](LICENSE) for details.
# langlens
