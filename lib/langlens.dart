/// LangLens — LLM Observability & Evaluation for Flutter/Dart
///
/// A comprehensive LLM observability & evaluation SDK supporting
/// both local (Ollama) and cloud LLMs (OpenAI, Anthropic, Google).
///
/// Features:
/// - **Tracing**: Hierarchical traces with nested spans for full observability
/// - **LLM Providers**: OpenAI, Anthropic, Google, Ollama, and custom providers
/// - **Evaluators**: Heuristic + LLM-as-judge evaluators (correctness, toxicity, PII, etc.)
/// - **Datasets & Experiments**: Create datasets, run experiments, compare results
/// - **Chains**: Composable sequential and conditional chains
/// - **Feedback**: Programmatic and human feedback scoring
/// - **Storage**: Pluggable storage (in-memory, file-based, or custom)
library langlens;

// Core
export 'src/core/client.dart';
export 'src/core/config.dart';
export 'src/core/exceptions.dart';

// Tracing
export 'src/tracing/trace.dart';
export 'src/tracing/span.dart';
export 'src/tracing/run.dart';
export 'src/tracing/tracer.dart';
export 'src/tracing/session.dart';

// LLM Providers
export 'src/llm/llm_provider.dart';
export 'src/llm/openai_provider.dart';
export 'src/llm/anthropic_provider.dart';
export 'src/llm/ollama_provider.dart';
export 'src/llm/google_provider.dart';
export 'src/llm/llm_response.dart';
export 'src/llm/chat_message.dart';
export 'src/llm/prompt_template.dart';

// Evaluators
export 'src/evaluators/evaluator.dart';
export 'src/evaluators/evaluator_result.dart';
export 'src/evaluators/evaluation_rule.dart';

// Heuristic Evaluators
export 'src/evaluators/heuristic/keyword_coverage.dart';
export 'src/evaluators/heuristic/regex_match.dart';
export 'src/evaluators/heuristic/length_check.dart';
export 'src/evaluators/heuristic/json_validity.dart';
export 'src/evaluators/heuristic/contains_check.dart';
export 'src/evaluators/heuristic/custom_heuristic.dart';
export 'src/evaluators/heuristic/medical_mention.dart';
export 'src/evaluators/heuristic/hallucination_heuristic.dart';

// LLM-as-Judge Evaluators
export 'src/evaluators/llm_judge/llm_judge_evaluator.dart';
export 'src/evaluators/llm_judge/correctness.dart';
export 'src/evaluators/llm_judge/helpfulness.dart';
export 'src/evaluators/llm_judge/relevance.dart';
export 'src/evaluators/llm_judge/user_satisfaction.dart';

// Safety Evaluators
export 'src/evaluators/safety/toxicity.dart';
export 'src/evaluators/safety/hallucination.dart';
export 'src/evaluators/safety/bias_fairness.dart';
export 'src/evaluators/safety/pii_leakage.dart';
export 'src/evaluators/safety/prompt_injection.dart';
export 'src/evaluators/safety/code_injection.dart';

// Datasets & Experiments
export 'src/datasets/dataset.dart';
export 'src/datasets/dataset_item.dart';
export 'src/datasets/experiment.dart';

// Chains
export 'src/chains/chain.dart';
export 'src/chains/sequential_chain.dart';
export 'src/chains/router_chain.dart';
export 'src/chains/tool.dart';

// Feedback
export 'src/feedback/feedback.dart';

// Storage
export 'src/storage/storage.dart';
export 'src/storage/memory_storage.dart';
export 'src/storage/file_storage.dart';
