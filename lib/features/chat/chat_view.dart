import 'package:flutter/material.dart';
import 'package:runanywhere/runanywhere.dart';

class ChatView extends StatefulWidget {
  const ChatView({super.key});

  @override
  State<ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<ChatView> {
  final TextEditingController _controller = TextEditingController();
  final List<ChatMessage> _messages = [];
  bool _isGenerating = false;
  bool _isModelLoaded = false;
  double _downloadProgress = 0.0;

  @override
  void initState() {
    super.initState();
    _loadModel();
  }

  Future<void> _loadModel() async {
    const modelId = 'lfm2-350m-q4_k_m';

    final isDownloaded =
        (await RunAnywhere.availableModels()).any((m) => m.id == modelId && m.localPath != null);

    if (!isDownloaded) {
      await for (final progress in RunAnywhere.downloadModel(modelId)) {
        setState(() {
          _downloadProgress = progress.percentage;
        });
        if (progress.state.isCompleted) break;
      }
    }

    await RunAnywhere.loadModel(modelId);
    setState(() {
      _isModelLoaded = true;
    });
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _isGenerating) return;

    _controller.clear();

    setState(() {
      _messages.add(ChatMessage(role: 'user', content: text));
      _messages.add(ChatMessage(role: 'assistant', content: ''));
      _isGenerating = true;
    });

    try {
      final options = LLMGenerationOptions(
        maxTokens: 256,
        temperature: 0.7,
      );

      final streamResult = await RunAnywhere.generateStream(text, options: options);

      String fullResponse = '';
      await for (final token in streamResult.stream) {
        fullResponse += token;
        setState(() {
          _messages.last = ChatMessage(role: 'assistant', content: fullResponse);
        });
      }

      // Get final metrics
      final metrics = await streamResult.result;
      debugPrint('Speed: ${metrics.tokensPerSecond.toStringAsFixed(1)} tok/s');

    } catch (e) {
      setState(() {
        _messages.last = ChatMessage(
          role: 'assistant',
          content: 'Error: ${e.toString()}',
        );
      });
    } finally {
      setState(() {
        _isGenerating = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('On-Device Chat'),
      ),
      body: Column(
        children: [
          if (!_isModelLoaded)
            LinearProgressIndicator(value: _downloadProgress),

          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final message = _messages[index];
                return MessageBubble(message: message);
              },
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: const InputDecoration(
                      hintText: 'Type a message...',
                      border: OutlineInputBorder(),
                    ),
                    enabled: _isModelLoaded && !_isGenerating,
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: Icon(_isGenerating ? Icons.stop : Icons.send),
                  onPressed: _isModelLoaded && !_isGenerating ? _sendMessage : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ChatMessage {
  final String role;
  final String content;

  ChatMessage({required this.role, required this.content});
}

class MessageBubble extends StatelessWidget {
  final ChatMessage message;

  const MessageBubble({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == 'user';

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          color: isUser ? Colors.blue : Colors.grey[800],
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          message.content.isEmpty ? '...' : message.content,
          style: const TextStyle(color: Colors.white),
        ),
      ),
    );
  }
}