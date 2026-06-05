## 1.0.0

* Initial release
* **LLM Providers**: OpenAI, Anthropic, Google Gemini, Ollama (local)
* **Tracing**: Hierarchical traces with nested spans, sessions, cost/token tracking
* **Evaluators (Heuristic)**: Keyword coverage, regex match, length check, JSON validity, contains check, custom functions
* **Evaluators (LLM-as-Judge)**: Correctness, helpfulness, relevance, user satisfaction
* **Evaluators (Safety)**: Toxicity, hallucination, bias/fairness, PII leakage, prompt injection, code injection
* **Datasets & Experiments**: Create datasets, run experiments with evaluators, aggregate scores
* **Chains**: Sequential chains, router chains, conditional chains, retry chains, pipe operator
* **Feedback**: Programmatic and human feedback, feedback keys
* **Tools**: LLM tool definitions, toolkit, OpenAI/Anthropic format conversion
* **Evaluation Rules**: Auto-scoring with configurable sampling
* **Storage**: In-memory and file-based storage backends, pluggable storage interface
* **Prompt Templates**: Variable substitution, partial application, chat prompt templates
