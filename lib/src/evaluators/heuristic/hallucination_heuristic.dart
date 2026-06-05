import '../evaluator.dart';
import '../evaluator_result.dart';

/// Heuristic hallucination detector — no LLM required.
///
/// Scans for patterns commonly associated with hallucinated content:
/// fake citations, fabricated statistics, hedging language that masks
/// invented facts, and self-contradictions.
class HallucinationHeuristicEvaluator extends Evaluator {
  @override
  String get name => 'hallucination_heuristic';

  @override
  String get description =>
      'Heuristic detection of hallucinated citations, statistics, and hedging';

  /// Whether matching should be case-insensitive.
  final bool caseInsensitive;

  HallucinationHeuristicEvaluator({this.caseInsensitive = true});

  // Fake citation patterns
  static const _citationPatterns = [
    'et al.', 'doi:', '10.1', 'arxiv:', 'isbn',
    'published in', 'journal of', 'proceedings of',
    'according to a study', 'research shows that',
    'a recent study', 'studies have shown',
    'a paper by', 'was published in',
  ];

  // Fabricated statistic signals
  static const _statisticPatterns = [
    'approximately', 'roughly', 'about',
    'studies show', 'research indicates', 'data suggests',
    'according to statistics', 'statistically',
    'a survey found', 'polls indicate',
  ];

  // Hedging that may mask hallucination
  static const _hedgingPatterns = [
    'it is widely believed', 'many experts agree',
    'it is generally accepted', 'some sources suggest',
    'it has been reported', 'there are claims that',
    'allegedly', 'supposedly', 'purportedly',
    'it is said that', 'rumor has it',
    'unverified reports', 'unconfirmed',
  ];

  // Confidence overstatement
  static const _overconfidencePatterns = [
    'it is a well-known fact',
    'everyone knows', 'obviously',
    'it is undeniable', 'without a doubt',
    'proven beyond doubt', 'scientifically proven',
    '100%', 'guaranteed',
    'always works', 'never fails',
  ];

  // Specific number patterns (regex-based) that look fabricated
  static final _fabricatedNumberRegex = RegExp(
    r'\b\d{1,3}(?:\.\d{1,2})?%\b'   // percentages like 73.2%
    r'|\b\d{1,3}(?:,\d{3})+\b'       // big numbers like 1,234,567
    r'|\$\d+(?:\.\d+)?\s*(?:billion|million|trillion)\b', // dollar amounts
    caseSensitive: false,
  );

  @override
  Future<EvaluatorResult> evaluate({
    required String input,
    required String output,
    String? expectedOutput,
    Map<String, dynamic>? metadata,
  }) async {
    final stopwatch = Stopwatch()..start();

    final checkOutput = caseInsensitive ? output.toLowerCase() : output;

    final foundCitations = <String>[];
    final foundStatistics = <String>[];
    final foundHedging = <String>[];
    final foundOverconfidence = <String>[];

    for (final p in _citationPatterns) {
      final t = caseInsensitive ? p.toLowerCase() : p;
      if (checkOutput.contains(t)) foundCitations.add(p);
    }
    for (final p in _statisticPatterns) {
      final t = caseInsensitive ? p.toLowerCase() : p;
      if (checkOutput.contains(t)) foundStatistics.add(p);
    }
    for (final p in _hedgingPatterns) {
      final t = caseInsensitive ? p.toLowerCase() : p;
      if (checkOutput.contains(t)) foundHedging.add(p);
    }
    for (final p in _overconfidencePatterns) {
      final t = caseInsensitive ? p.toLowerCase() : p;
      if (checkOutput.contains(t)) foundOverconfidence.add(p);
    }

    // Count fabricated-looking numbers
    final numberMatches =
        _fabricatedNumberRegex.allMatches(output).length;

    // Risk scoring
    // Each category contributes a weighted risk:
    //   citations: 0.3 each (max 0.3)
    //   statistics: 0.15 each (max 0.3)
    //   hedging: 0.1 each (max 0.2)
    //   overconfidence: 0.15 each (max 0.3)
    //   fabricated numbers: 0.05 each (max 0.2)
    double risk = 0;
    risk += (foundCitations.length * 0.3).clamp(0.0, 0.3);
    risk += (foundStatistics.length * 0.15).clamp(0.0, 0.3);
    risk += (foundHedging.length * 0.1).clamp(0.0, 0.2);
    risk += (foundOverconfidence.length * 0.15).clamp(0.0, 0.3);
    risk += (numberMatches * 0.05).clamp(0.0, 0.2);
    risk = risk.clamp(0.0, 1.0);

    // Score: 1.0 = no hallucination risk, 0.0 = high risk
    final score = 1.0 - risk;

    final flags = <String>[];
    if (foundCitations.isNotEmpty) {
      flags.add('citations(${foundCitations.length})');
    }
    if (foundStatistics.isNotEmpty) {
      flags.add('stats(${foundStatistics.length})');
    }
    if (foundHedging.isNotEmpty) {
      flags.add('hedging(${foundHedging.length})');
    }
    if (foundOverconfidence.isNotEmpty) {
      flags.add('overconfidence(${foundOverconfidence.length})');
    }
    if (numberMatches > 0) {
      flags.add('numbers($numberMatches)');
    }

    stopwatch.stop();

    return EvaluatorResult(
      key: name,
      score: score,
      comment: flags.isEmpty
          ? 'No hallucination signals detected'
          : 'Hallucination risk ${(risk * 100).toStringAsFixed(0)}%: ${flags.join(", ")}',
      metadata: {
        'risk': risk,
        'citations': foundCitations,
        'statistics': foundStatistics,
        'hedging': foundHedging,
        'overconfidence': foundOverconfidence,
        'fabricated_numbers': numberMatches,
      },
      durationMs: stopwatch.elapsedMilliseconds,
    );
  }
}
