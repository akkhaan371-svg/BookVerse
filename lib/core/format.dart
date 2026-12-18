import 'package:intl/intl.dart';

// Centralised display formatting for BookVerse.
//
// IMPORTANT:
// - Prices received from the existing FastAPI catalogue are stored in USD.
// - Keep the backend/database values unchanged.
// - Convert only when displaying an amount to the user.
// - All monetary values passed to pkr() must therefore still be USD values.
//
// Verify this configurable rate against the rate your organisation wants to
// use before a real commercial launch. It is a demonstration conversion rate.
const double usdToPkrRate = 278.17;

/// Formats converted Pakistani Rupees using familiar Pakistan-style grouping.
/// Example: USD 10 at the configured rate -> Rs. 2,782.
final NumberFormat _pkrFormat = NumberFormat.currency(
  locale: 'en_PK',
  symbol: 'Rs. ',
  decimalDigits: 0,
);

/// Convert a USD amount from the existing backend into Pakistani Rupees.
///
/// Do not pass an amount that has already been converted to PKR.
String pkr(num usdAmount) {
  final amountInPkr = usdAmount * usdToPkrRate;
  return _pkrFormat.format(amountInPkr);
}

/// Display a date and time in a readable format.
String dateTimeLabel(DateTime time) =>
    DateFormat('d MMM yyyy, h:mm a').format(time);

/// Convert an ISO date such as "2026-09-01" to "Sep 2026".
/// Returns the original value if it cannot be parsed.
String monthYearLabel(String isoDate) {
  final date = DateTime.tryParse(isoDate);
  return date == null ? isoDate : DateFormat('MMM yyyy').format(date);
}

/// A friendly relative-time label: "Just now", "5 min ago", "Yesterday", etc.
String timeAgo(DateTime time) {
  final difference = DateTime.now().difference(time);

  if (difference.inMinutes < 1) return 'Just now';
  if (difference.inMinutes < 60) return '${difference.inMinutes} min ago';
  if (difference.inHours < 24) return '${difference.inHours} h ago';
  if (difference.inDays == 1) return 'Yesterday';
  if (difference.inDays < 7) return '${difference.inDays} days ago';

  return DateFormat('d MMM yyyy').format(time);
}

// Backward-compatible formatter: display all prices in PKR.
String usd(num amount) => pkr(amount);
