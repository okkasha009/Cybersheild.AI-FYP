import 'package:cybershield_ai/constant/colors/colors.dart';
import 'package:cybershield_ai/data/models/support_message_model.dart';
import 'package:cybershield_ai/data/models/support_thread_model.dart';
import 'package:cybershield_ai/data/services/support_chat_service.dart';
import 'package:cybershield_ai/shared/widgets/support_message_bubble.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class SupportChatScreen extends StatefulWidget {
  const SupportChatScreen({super.key});

  @override
  State<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends State<SupportChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  late final SupportChatService _chatService;
  late Future<SupportThreadModel> _threadFuture;

  bool _isSending = false;
  bool _isMarkingRead = false;
  bool _didInitialScroll = false;
  String? _lastMessageId;

  @override
  void initState() {
    super.initState();
    _chatService = Provider.of<SupportChatService>(context, listen: false);
    _threadFuture = _initializeThread();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<SupportThreadModel> _initializeThread() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError('No authenticated user found.');
    }

    final thread = await _chatService.ensureUserThread(
      userId: user.uid,
      userName: user.displayName ?? '',
      userEmail: user.email ?? '',
    );

    await _chatService.markThreadReadForUser(thread.threadId);
    return thread;
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: AppColors.brandNavy,
      body: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _CircuitPainter(
                color: AppColors.brandCyan.withOpacity(0.06),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: user == null
                      ? _buildNotSignedInState()
                      : FutureBuilder<SupportThreadModel>(
                          future: _threadFuture,
                          builder: (context, snapshot) {
                            if (snapshot.connectionState ==
                                ConnectionState.waiting) {
                              return _buildLoadingState(
                                message: 'Connecting to support chat...',
                              );
                            }

                            if (snapshot.hasError || !snapshot.hasData) {
                              return _buildErrorState(
                                message:
                                    'Unable to open support chat right now.',
                              );
                            }

                            return _buildThreadView(
                              thread: snapshot.data!,
                              userId: user.uid,
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.brandNavy,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(
              Icons.arrow_back_ios_new,
              color: AppColors.trustWhite,
              size: 20,
            ),
            style: IconButton.styleFrom(
              backgroundColor: AppColors.trustWhite.withOpacity(0.1),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.brandCyan.withOpacity(0.18),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.brandCyan.withOpacity(0.45)),
            ),
            child: const Icon(
              Icons.support_agent,
              color: AppColors.brandCyan,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Support Chat',
                  style: TextStyle(
                    color: AppColors.trustWhite,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.3,
                  ),
                ),
                Text(
                  'Live help from CyberShield admin',
                  style: TextStyle(
                    color: AppColors.trustWhite.withOpacity(0.72),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThreadView({
    required SupportThreadModel thread,
    required String userId,
  }) {
    return Column(
      children: [
        Expanded(
          child: StreamBuilder<List<SupportMessageModel>>(
            stream: _chatService.watchMessages(thread.threadId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return _buildLoadingState(message: 'Loading conversation...');
              }

              if (snapshot.hasError) {
                return _buildErrorState(
                  message: 'Failed to load messages. Please try again.',
                );
              }

              final messages = snapshot.data ?? const <SupportMessageModel>[];

              if (messages.isNotEmpty) {
                _scheduleScrollToBottom(messages.last.messageId);
                _markIncomingMessagesAsRead(thread.threadId, messages);
              }

              if (messages.isEmpty) {
                return _buildEmptyState();
              }

              return ListView.builder(
                controller: _scrollController,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
                itemCount: messages.length,
                itemBuilder: (context, index) {
                  final message = messages[index];
                  return SupportMessageBubble(
                    messageText: message.text,
                    timestamp: message.createdAt,
                    isMine: message.isFromUser,
                    isRead: message.isRead,
                    showReadState: message.isFromUser,
                  );
                },
              );
            },
          ),
        ),
        _buildComposer(
          threadId: thread.threadId,
          senderId: userId,
        ),
      ],
    );
  }

  Widget _buildComposer({
    required String threadId,
    required String senderId,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.brandNavy,
        border: Border(
          top: BorderSide(color: Colors.white.withOpacity(0.1)),
        ),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _messageController,
                textInputAction: TextInputAction.send,
                minLines: 1,
                maxLines: 5,
                style: const TextStyle(
                  color: AppColors.trustWhite,
                  fontSize: 14,
                ),
                cursorColor: AppColors.brandCyan,
                decoration: InputDecoration(
                  hintText: 'Type your message...',
                  hintStyle: TextStyle(
                    color: AppColors.trustWhite.withOpacity(0.6),
                    fontSize: 13,
                  ),
                  filled: true,
                  fillColor: Colors.white.withOpacity(0.08),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: Colors.white.withOpacity(0.2),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: AppColors.brandCyan.withOpacity(0.8),
                      width: 1.4,
                    ),
                  ),
                ),
                onSubmitted: (_) => _sendMessage(
                  threadId: threadId,
                  senderId: senderId,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: AppColors.brandCyan,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.brandCyan.withOpacity(0.32),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: IconButton(
                onPressed: _isSending
                    ? null
                    : () => _sendMessage(
                        threadId: threadId,
                        senderId: senderId,
                      ),
                icon: _isSending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            AppColors.brandNavy,
                          ),
                        ),
                      )
                    : const Icon(
                        Icons.send_rounded,
                        color: AppColors.brandNavy,
                        size: 20,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _sendMessage({
    required String threadId,
    required String senderId,
  }) async {
    final rawText = _messageController.text;
    final trimmedText = rawText.trim();
    if (trimmedText.isEmpty) {
      return;
    }

    FocusScope.of(context).unfocus();
    _messageController.clear();

    setState(() {
      _isSending = true;
    });

    try {
      await _chatService.sendUserMessage(
        threadId: threadId,
        userId: senderId,
        text: trimmedText,
      );
      await _chatService.markThreadReadForUser(threadId);
      _scrollToBottom(animated: true);
    } catch (_) {
      if (!mounted) {
        return;
      }

      _messageController.text = rawText;
      _messageController.selection = TextSelection.fromPosition(
        TextPosition(offset: _messageController.text.length),
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Message could not be sent. Please retry.'),
          backgroundColor: AppColors.threatRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;
        });
      }
    }
  }

  void _scheduleScrollToBottom(String latestMessageId) {
    if (_lastMessageId == latestMessageId && _didInitialScroll) {
      return;
    }

    final shouldAnimate = _didInitialScroll;
    _lastMessageId = latestMessageId;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToBottom(animated: shouldAnimate);
    });

    _didInitialScroll = true;
  }

  void _scrollToBottom({required bool animated}) {
    if (!_scrollController.hasClients) {
      return;
    }

    final targetOffset = _scrollController.position.maxScrollExtent;
    if (animated) {
      _scrollController.animateTo(
        targetOffset,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
      return;
    }

    _scrollController.jumpTo(targetOffset);
  }

  void _markIncomingMessagesAsRead(
    String threadId,
    List<SupportMessageModel> messages,
  ) {
    if (_isMarkingRead) {
      return;
    }

    final hasUnreadAdminMessage = messages.any(
      (message) => message.isFromAdmin && !message.isRead,
    );

    if (!hasUnreadAdminMessage) {
      return;
    }

    _isMarkingRead = true;
    _chatService
        .markThreadReadForUser(threadId)
        .whenComplete(() => _isMarkingRead = false);
  }

  Widget _buildLoadingState({required String message}) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(color: AppColors.brandCyan),
          const SizedBox(height: 12),
          Text(
            message,
            style: TextStyle(
              color: AppColors.trustWhite.withOpacity(0.8),
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withOpacity(0.2)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.chat_bubble_outline,
                color: AppColors.brandCyan,
                size: 28,
              ),
              const SizedBox(height: 10),
              const Text(
                'Start a conversation with support',
                style: TextStyle(
                  color: AppColors.trustWhite,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Ask your question and the admin team will reply here in real time.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.trustWhite.withOpacity(0.74),
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState({required String message}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: AppColors.threatRed, size: 32),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.trustWhite.withOpacity(0.84),
                fontSize: 13,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _threadFuture = _initializeThread();
                });
              },
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotSignedInState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withOpacity(0.2)),
          ),
          child: const Text(
            'Please sign in to use support chat.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.trustWhite,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _CircuitPainter extends CustomPainter {
  _CircuitPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    final seed = DateTime.now().millisecondsSinceEpoch;
    for (var i = 0; i < 30; i++) {
      final x = (seed * (i + 7) * 13) % size.width;
      final y = (seed * (i + 11) * 17) % size.height;
      final endX = x + ((seed * (i + 3) * 7) % 60) - 30;
      final endY = y + ((seed * (i + 5) * 11) % 60) - 30;
      canvas.drawLine(Offset(x, y), Offset(endX, endY), paint);
      canvas.drawCircle(
        Offset(x, y),
        2,
        Paint()
          ..color = color
          ..style = PaintingStyle.fill,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
