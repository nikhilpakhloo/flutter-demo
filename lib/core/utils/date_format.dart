const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// "Just now", "5 min ago", "Today, 14:05", "Yesterday", "Dec 3", "Dec 3, 2025".
String friendlyDate(DateTime date, {DateTime? now}) {
  now ??= DateTime.now();
  final diff = now.difference(date);
  if (diff.inSeconds < 60) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';

  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(date.year, date.month, date.day);
  final hh = date.hour.toString().padLeft(2, '0');
  final mm = date.minute.toString().padLeft(2, '0');
  if (day == today) return 'Today, $hh:$mm';
  if (today.difference(day).inDays == 1) return 'Yesterday';

  final md = '${_months[date.month - 1]} ${date.day}';
  return date.year == now.year ? md : '$md, ${date.year}';
}
