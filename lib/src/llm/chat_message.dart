/// Represents a chat message for LLM interactions.
class ChatMessage {
  final String role;
  final String content;
  final String? name;
  final Map<String, dynamic>? functionCall;
  final List<Map<String, dynamic>>? toolCalls;

  const ChatMessage({
    required this.role,
    required this.content,
    this.name,
    this.functionCall,
    this.toolCalls,
  });

  /// Creates a system message.
  const ChatMessage.system(this.content)
      : role = 'system',
        name = null,
        functionCall = null,
        toolCalls = null;

  /// Creates a user message.
  const ChatMessage.user(this.content)
      : role = 'user',
        name = null,
        functionCall = null,
        toolCalls = null;

  /// Creates an assistant message.
  const ChatMessage.assistant(this.content)
      : role = 'assistant',
        name = null,
        functionCall = null,
        toolCalls = null;

  /// Creates a tool/function result message.
  ChatMessage.tool(this.content, {required String toolCallId})
      : role = 'tool',
        name = toolCallId,
        functionCall = null,
        toolCalls = null;

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{
      'role': role,
      'content': content,
    };
    if (name != null) json['name'] = name;
    if (functionCall != null) json['function_call'] = functionCall;
    if (toolCalls != null) json['tool_calls'] = toolCalls;
    return json;
  }

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      role: json['role'] as String,
      content: json['content'] as String? ?? '',
      name: json['name'] as String?,
      functionCall: json['function_call'] as Map<String, dynamic>?,
      toolCalls: (json['tool_calls'] as List<dynamic>?)
          ?.cast<Map<String, dynamic>>(),
    );
  }

  @override
  String toString() => 'ChatMessage($role: ${content.length > 50 ? '${content.substring(0, 50)}...' : content})';
}
