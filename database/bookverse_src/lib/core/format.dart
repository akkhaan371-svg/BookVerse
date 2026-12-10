import 'package:intl/intl.dart';

// Small formatting helpers so every screen shows money and dates the same way.

final NumberFormat _usdFormat = NumberFormat.currency(locale: 'en_US', symbol: r'$');

/// 12.9 -> "$12.90"
String usd(num amount) => _usdFormat.format(amount);

/// 26 Oct 2026, 8:15 PM
String dateTimeLabel(DateTime time) => DateFormat('d MMM yyyy, h:mm a').format(time);

/// "2026-09-01" -> "Sep 2026" (falls back to the raw text if it can't be read)
String monthYearLabel(String isoDate) {
  final date = DateTime.tryParse(isoDate);
  return date == null ? isoDate : DateFormat('MMM yyyy').format(date);
}

/// A friendly "recently" label: "Just now", "5 min ago", "Yesterday", ...
String timeAgo(DateTime time) {
  final difference = DateTime.now().difference(time);
  if (difference.inMinutes < 1) return 'Just now';
  if (difference.inMinutes < 60) return '${difference.inMinutes} min ago';
  if (difference.inHours < 24) return '${difference.inHours} h ago';
  if (difference.inDays == 1) return 'Yesterday';
  if (difference.inDays < 7) return '${difference.inDays} days ago';
  return DateFormat('d MMM yyyy').format(time);
}
