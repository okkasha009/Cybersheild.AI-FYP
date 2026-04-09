import 'package:cybershield_ai/constant/colors/colors.dart';
import 'package:cybershield_ai/data/models/support_message_model.dart';
import 'package:cybershield_ai/data/models/support_thread_model.dart';
import 'package:cybershield_ai/data/services/support_chat_service.dart';
import 'package:cybershield_ai/shared/widgets/support_message_bubble.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class AdminSupportChatScreen extends StatefulWidget {
  const AdminSupportChatScreen({
    super.key,
    required this.thread,
  });

  final SupportThreadModel thread;

  @override
  State<AdminSupportChatScreen> createState() => _AdminSupportChatScreenState();
}

class _AdminSupportChatScreenState extends State<AdminSupportChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  late final SupportChatService _chatService;

  bool _isSending = false;
  bool _isMarkingRead = false;
  bool _didInitialScroll = false;
  String? _lastMessageId;

  @override
  void initState() {
    super.initState();
    _chatService = Provider.of<SupportChatService>(context, listen: false);
    Future<void>.microtask(
      () => _chatService.markThreadReadForAdmin(widget.thread.threadId),
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final displayName = widget.thread.userName.trim().isEmpty
        ? 'User'
        : widget.thread.userName;
    final email = widget.thread.userEmail.trim();

    return Scaffold(
      backgroundColor: AppColors.brandNavy,
      appBar: AppBar(
        backgroundColor: AppColors.brandNavy,
        elevation: 0,
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              displayName,
              style: const TextStyle(
                color: AppColors.trustWhite,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (email.isNotEmpty)
              Text(
                email,
                style: TextStyle(
                  color: AppColors.trustWhite.withOpacity(0.7),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<SupportMessageModel>>(
              stream: _chatService.watchMessages(widget.thread.threadId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return _buildLoadingState();
                }

                if (snapshot.hasError) {
                  return _buildErrorState();
                }

                final messages = snapshot.data ?? const <SupportMessageModel>[];

                if (messages.isNotEmpty) {
                  _scheduleScrollToBottom(messages.last.messageId);
                  _markIncomingMessagesAsRead(messages);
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
                      isMine: message.isFromAdmin,
                      isRead: message.isRead,
                      showReadState: message.isFromAdmin,
                    );
                  },
                );
              },
            ),
          ),
          _buildComposer(),
        ],
      ),
    );
  }

  Widget _buildComposer() {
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
                  hintText: 'Reply to user...',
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
                onSubmitted: (_) => _sendMessage(),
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
                onPressed: _isSending ? null : _sendMessage,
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

  Future<void> _sendMessage() async {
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
      await _chatService.sendAdminMessage(
        threadId: widget.thread.threadId,
        text: trimmedText,
      );
      await _chatService.markThreadReadForAdmin(widget.thread.threadId);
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
          content: Text('Reply could not be sent. Please retry.'),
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

  void _markIncomingMessagesAsRead(List<SupportMessageModel> messages) {
    if (_isMarkingRead) {
      return;
    }

    final hasUnreadUserMessage = messages.any(
      (message) => message.isFromUser && !message.isRead,
    );

    if (!hasUnreadUserMessage) {
      return;
    }

    _isMarkingRead = true;
    _chatService
        .markThreadReadForAdmin(widget.thread.threadId)
        .whenComplete(() => _isMarkingRead = false);
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(color: AppColors.brandCyan),
          const SizedBox(height: 12),
          Text(
            'Loading conversation...',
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

  Widget _buildErrorState() {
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
            'Could not load this support thread.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.threatRed,
              fontSize: 13,
              height: 1.35,
            ),
          ),
        ),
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
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.chat_outlined,
                color: AppColors.brandCyan,
                size: 28,
              ),
              SizedBox(height: 10),
              Text(
                'No messages yet',
                style: TextStyle(
                  color: AppColors.trustWhite,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Send the first reply to start this support conversation.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.mutedSteel,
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
}
