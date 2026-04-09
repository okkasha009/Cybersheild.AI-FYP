String historyDateLabel(DateTime timestamp) {
  final now = DateTime.now();
  final startOfToday = DateTime(now.year, now.month, now.day);
  final startOfTarget = DateTime(
    timestamp.year,
    timestamp.month,
    timestamp.day,
  );
  final diff = startOfToday.difference(startOfTarget).inDays;

  if (diff == 0) {
    return 'Today';
  }
  if (diff == 1) {
    return 'Yesterday';
  }
  return '$diff days ago';
}

String formatClockTime(DateTime timestamp) {
  final hour = timestamp.hour;
  final minute = timestamp.minute.toString().padLeft(2, '0');
  final period = hour >= 12 ? 'PM' : 'AM';
  final hour12 = hour % 12 == 0 ? 12 : hour % 12;
  return '$hour12:$minute $period';
}
