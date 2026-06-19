import 'package:cybershield_ai/Screens/Admin/screens/admin_support_chat_screen.dart';
import 'package:cybershield_ai/constant/colors/colors.dart';
import 'package:cybershield_ai/data/models/support_thread_model.dart';
import 'package:cybershield_ai/data/services/support_chat_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class AdminSupportNotificationsScreen extends StatelessWidget {
  const AdminSupportNotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final supportChatService = Provider.of<SupportChatService>(
      context,
      listen: false,
    );

    return Scaffold(
      backgroundColor: AppColors.brandNavy,
      appBar: AppBar(
        backgroundColor: AppColors.brandNavy,
        elevation: 0,
        title: const Text('Support Notifications'),
      ),
      body: StreamBuilder<List<SupportThreadModel>>(
        stream: supportChatService.watchUnreadAdminThreads(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.brandCyan),
            );
          }

          if (snapshot.hasError) {
            return _NotificationStatePanel(
              message: 'Could not load support notifications. Pull to retry.',
              color: AppColors.threatRed,
            );
          }

          final notifications = snapshot.data ?? const <SupportThreadModel>[];
          if (notifications.isEmpty) {
            return const _NotificationStatePanel(
              message: 'No unread support notifications.',
              color: AppColors.mutedSteel,
            );
          }

          return RefreshIndicator(
            onRefresh: () async {},
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
              itemBuilder: (context, index) {
                final thread = notifications[index];
                return _SupportNotificationTile(thread: thread);
              },
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemCount: notifications.length,
            ),
          );
        },
      ),
    );
  }
}

class _SupportNotificationTile extends StatelessWidget {
  const _SupportNotificationTile({required this.thread});

  final SupportThreadModel thread;

  @override
  Widget build(BuildContext context) {
    final supportChatService = Provider.of<SupportChatService>(
      context,
      listen: false,
    );

    final name = thread.userName.trim().isEmpty ? 'User' : thread.userName;
    final email = thread.userEmail.trim();
    final message = thread.lastMessage.trim().isEmpty
        ? 'No message preview available'
        : thread.lastMessage.trim();

    return Material(
      color: Colors.white.withOpacity(0.08),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () async {
          await supportChatService.markThreadReadForAdmin(thread.threadId);
          if (!context.mounted) {
            return;
          }
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => AdminSupportChatScreen(thread: thread),
            ),
          );
        },
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withOpacity(0.18)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.mark_chat_unread_rounded,
                color: AppColors.brandCyan,
                size: 22,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.trustWhite,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _formatTime(thread.lastMessageAt ?? thread.updatedAt),
                          style: TextStyle(
                            color: AppColors.trustWhite.withOpacity(0.72),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    if (email.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.mutedSteel,
                          fontSize: 12,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.trustWhite.withOpacity(0.9),
                        fontSize: 13,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.threatRed,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        thread.unreadCountForAdmin > 99
                            ? '99+ unread'
                            : '${thread.unreadCountForAdmin} unread',
                        style: const TextStyle(
                          color: AppColors.trustWhite,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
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

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final sameDay =
        now.year == time.year && now.month == time.month && now.day == time.day;
    if (sameDay) {
      final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
      final minute = time.minute.toString().padLeft(2, '0');
      final period = time.hour >= 12 ? 'PM' : 'AM';
      return '$hour:$minute $period';
    }

    return '${time.month}/${time.day}/${time.year.toString().substring(2)}';
  }
}

class _NotificationStatePanel extends StatelessWidget {
  const _NotificationStatePanel({
    required this.message,
    required this.color,
  });

  final String message;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withOpacity(0.18)),
          ),
          child: Text(
            message,
            style: TextStyle(
              color: color,
              fontSize: 13,
              height: 1.35,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
