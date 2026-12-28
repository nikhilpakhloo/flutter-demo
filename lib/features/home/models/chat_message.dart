class ChatMessage {
  ChatMessage({
    required this.text,
    required this.isUser,
    this.sendToModel = true,
  });

  /// Mutable because the reply grows as it streams in.
  String text;
  final bool isUser;

  /// False for text the app wrote itself (greeting, errors), which must not
  /// be passed to the model as part of the conversation.
  bool sendToModel;
}
