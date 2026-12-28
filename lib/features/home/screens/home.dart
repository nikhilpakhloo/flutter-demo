
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:notes/features/home/models/chat_message.dart';
import 'package:notes/features/home/services/ollama_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.service});

  /// Overridable for tests.
  final OllamaService? service;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _messageController =
      TextEditingController();

  final ScrollController _scrollController = ScrollController();

  late final OllamaService _service = widget.service ?? OllamaService();

  /// Non-null while a reply is being generated.
  StreamSubscription<String>? _reply;

  final List<ChatMessage> messages = [_greeting()];

  static ChatMessage _greeting() => ChatMessage(
    text: 'Hello! 👋 I am Gemma AI. How can I help you today?',
    isUser: false,
    sendToModel: false,
  );

  void sendMessage() {
    final text = _messageController.text.trim();

    if (text.isEmpty || _reply != null) return;

    // Close keyboard
    FocusScope.of(context).unfocus();
    _messageController.clear();

    messages.add(ChatMessage(text: text, isUser: true));
    final history = messages.where((m) => m.sendToModel).toList();
    final reply = ChatMessage(text: '', isUser: false);

    setState(() {
      messages.add(reply);
      _reply = _service.chat(history).listen(
        (chunk) {
          final followReply = _isNearBottom;
          setState(() => reply.text += chunk);
          if (followReply) _scrollToBottom();
        },
        onError: (Object error) {
          final message = error is OllamaException
              ? error.message
              : 'Something went wrong. Please try again.';
          setState(() {
            _reply = null;
            if (reply.text.isEmpty) {
              reply.text = message;
              reply.sendToModel = false;
            } else {
              // Keep the partial reply and report the problem below it.
              messages.add(
                ChatMessage(text: message, isUser: false, sendToModel: false),
              );
            }
          });
          _scrollToBottom();
        },
        onDone: () => setState(() {
          _reply = null;
          if (reply.text.isEmpty) messages.remove(reply);
        }),
        cancelOnError: true,
      );
    });

    _scrollToBottom();
  }

  void stopReply() {
    _reply?.cancel();
    setState(() {
      _reply = null;
      // Drop the placeholder if nothing had arrived yet.
      if (messages.last.text.isEmpty) messages.removeLast();
    });
  }

  bool get _isNearBottom =>
      !_scrollController.hasClients ||
      _scrollController.position.extentAfter < 80;

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      }
    });
  }

  void newChat() {
    FocusScope.of(context).unfocus();
    _reply?.cancel();

    setState(() {
      _reply = null;
      messages
        ..clear()
        ..add(_greeting());
    });
  }

  @override
  void dispose() {
    _reply?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const backgroundColor = Color(0xFF121212);
    const cardColor = Color(0xFF252525);
    const primaryColor = Color(0xFF8B7CFF);

    return GestureDetector(
      // Close keyboard when tapping outside TextField
      onTap: () {
        FocusScope.of(context).unfocus();
      },
      child: Scaffold(
        backgroundColor: backgroundColor,

        appBar: AppBar(
          backgroundColor: backgroundColor,
          foregroundColor: Colors.white,
          elevation: 0,
          title: const Row(
            children: [
              Icon(
                Icons.auto_awesome,
                color: primaryColor,
                size: 25,
              ),
              SizedBox(width: 10),
              Text(
                'Gemma AI',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              onPressed: newChat,
              icon: const Icon(Icons.add),
              tooltip: 'New chat',
            ),
            const SizedBox(width: 8),
          ],
        ),

        body: SafeArea(
          child: Column(
            children: [
              // Chat messages
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    final isUser = message.isUser;

                    return Align(
                      alignment: isUser
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        constraints: BoxConstraints(
                          maxWidth:
                              MediaQuery.of(context).size.width * 0.78,
                        ),
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isUser
                              ? primaryColor
                              : cardColor,
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(18),
                            topRight: const Radius.circular(18),
                            bottomLeft: Radius.circular(
                              isUser ? 18 : 4,
                            ),
                            bottomRight: Radius.circular(
                              isUser ? 4 : 18,
                            ),
                          ),
                        ),
                        child: Text(
                          message.text.isEmpty ? 'Thinking…' : message.text,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            height: 1.5,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

              // Message input
              Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                decoration: const BoxDecoration(
                  color: backgroundColor,
                  border: Border(
                    top: BorderSide(
                      color: Colors.white12,
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        style: const TextStyle(
                          color: Colors.white,
                        ),
                        minLines: 1,
                        maxLines: 5,
                        textInputAction: TextInputAction.send,
                        decoration: InputDecoration(
                          hintText: 'Ask Gemma anything...',
                          hintStyle: const TextStyle(
                            color: Colors.white54,
                          ),
                          filled: true,
                          fillColor: cardColor,
                          contentPadding:
                              const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 14,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(28),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        onSubmitted: (_) => sendMessage(),
                      ),
                    ),

                    const SizedBox(width: 10),

                    Container(
                      decoration: const BoxDecoration(
                        color: primaryColor,
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        onPressed: _reply == null ? sendMessage : stopReply,
                        tooltip: _reply == null ? 'Send' : 'Stop',
                        icon: Icon(
                          _reply == null
                              ? Icons.send_rounded
                              : Icons.stop_rounded,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
