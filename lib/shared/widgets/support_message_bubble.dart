import 'package:cybershield_ai/constant/colors/colors.dart';
import 'package:flutter/material.dart';

class SupportMessageBubble extends StatelessWidget {
  const SupportMessageBubble({
    super.key,
    required this.messageText,
    required this.timestamp,
    required this.isMine,
    this.isRead = false,
    this.showReadState = false,
  });

  final String messageText;
  final DateTime timestamp;
  final bool isMine;
  final bool isRead;
  final bool showReadState;

  @override
  Widget build(BuildContext context) {
    final horizontalAlignment = isMine
        ? CrossAxisAlignment.end
        : CrossAxisAlignment.start;
    final bubbleColor = isMine
        ? AppColors.brandCyan.withOpacity(0.92)
        : Colors.white.withOpacity(0.12);
    final textColor = isMine ? AppColors.textPrimary : AppColors.trustWhite;

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: bubbleColor,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(14),
              topRight: const Radius.circular(14),
              bottomLeft: Radius.circular(isMine ? 14 : 4),
              bottomRight: Radius.circular(isMine ? 4 : 14),
            ),
            border: Border.all(
              color: isMine
                  ? AppColors.brandCyan.withOpacity(0.2)
                  : Colors.white.withOpacity(0.18),
            ),
          ),
          child: Column(
            crossAxisAlignment: horizontalAlignment,
            children: [
              Text(
                messageText,
                style: TextStyle(
                  color: textColor,
                  fontSize: 14,
                  height: 1.35,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _formatTimestamp(timestamp),
                    style: TextStyle(
                      color: isMine
                          ? AppColors.textPrimary.withOpacity(0.78)
                          : AppColors.trustWhite.withOpacity(0.72),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (showReadState && isMine) ...[
                    const SizedBox(width: 6),
                    Icon(
                      isRead ? Icons.done_all : Icons.done,
                      size: 14,
                      color: isRead
                          ? AppColors.safeGreen
                          : AppColors.textPrimary.withOpacity(0.66),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTimestamp(DateTime time) {
    final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.hour >= 12 ? 'PM' : 'AM';
    final now = DateTime.now();
    final sameDay = now.year == time.year &&
        now.month == time.month &&
        now.day == time.day;

    if (sameDay) {
      return '$hour:$minute $period';
    }

    return '${time.month}/${time.day} $hour:$minute $period';
  }
}
