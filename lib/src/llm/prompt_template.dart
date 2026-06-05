/// A prompt template with variable substitution.
///
/// ```dart
/// final template = PromptTemplate(
///   'Summarize in {language}: {text}',
///   inputVariables: ['language', 'text'],
/// );
/// final prompt = template.format({'language': 'Spanish', 'text': 'Hello world'});
/// ```
class PromptTemplate {
  final String template;
  final List<String> inputVariables;
  final Map<String, String> partialVariables;

  /// Creates a prompt template.
  ///
  /// If [inputVariables] is not provided, they are extracted from
  /// `{variable}` patterns in the template.
  PromptTemplate(
    this.template, {
    List<String>? inputVariables,
    this.partialVariables = const {},
  }) : inputVariables = inputVariables ?? _extractVariables(template);

  static List<String> _extractVariables(String template) {
    final regex = RegExp(r'\{(\w+)\}');
    return regex.allMatches(template).map((m) => m.group(1)!).toList();
  }

  /// Format the template with the given variables.
  String format(Map<String, String> variables) {
    final merged = {...partialVariables, ...variables};
    var result = template;
    for (final entry in merged.entries) {
      result = result.replaceAll('{${entry.key}}', entry.value);
    }
    return result;
  }

  /// Create a new template with some variables pre-filled.
  PromptTemplate partial(Map<String, String> variables) {
    return PromptTemplate(
      template,
      inputVariables:
          inputVariables.where((v) => !variables.containsKey(v)).toList(),
      partialVariables: {...partialVariables, ...variables},
    );
  }

  /// Creates a chat prompt from a list of message templates.
  static ChatPromptTemplate chat(List<MessageTemplate> messages) {
    return ChatPromptTemplate(messages);
  }

  @override
  String toString() => 'PromptTemplate(vars: $inputVariables)';
}

/// A template for a single chat message.
class MessageTemplate {
  final String role;
  final String template;

  const MessageTemplate({required this.role, required this.template});
  const MessageTemplate.system(this.template) : role = 'system';
  const MessageTemplate.user(this.template) : role = 'user';
  const MessageTemplate.assistant(this.template) : role = 'assistant';

  Map<String, String> format(Map<String, String> variables) {
    var result = template;
    for (final entry in variables.entries) {
      result = result.replaceAll('{${entry.key}}', entry.value);
    }
    return {'role': role, 'content': result};
  }
}

/// A chat prompt template composed of multiple message templates.
class ChatPromptTemplate {
  final List<MessageTemplate> messages;

  const ChatPromptTemplate(this.messages);

  List<Map<String, String>> format(Map<String, String> variables) {
    return messages.map((m) => m.format(variables)).toList();
  }

  List<String> get inputVariables {
    final vars = <String>{};
    final regex = RegExp(r'\{(\w+)\}');
    for (final msg in messages) {
      vars.addAll(regex.allMatches(msg.template).map((m) => m.group(1)!));
    }
    return vars.toList();
  }
}
