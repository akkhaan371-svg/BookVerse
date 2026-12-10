/// The kinds of things we record in a reader's history.
enum ActivityType {
  opened('Opened'),
  startedReading('Started reading'),
  resumedReading('Resumed reading'),
  addedToShelf('Added to shelf'),
  removedFromShelf('Removed from shelf'),
  ordered('Ordered');

  const ActivityType(this.label);
  final String label;
}

/// One line in the Reading History screen.
class ActivityEntry {
  const ActivityEntry({
    required this.type,
    required this.bookId,
    required this.bookTitle,
    required this.time,
  });

  final ActivityType type;
  final String bookId;
  final String bookTitle;
  final DateTime time;

  Map<String, dynamic> toJson() => {
    'type': type.name,
    'bookId': bookId,
    'bookTitle': bookTitle,
    'time': time.toIso8601String(),
  };

  factory ActivityEntry.fromJson(Map<String, dynamic> json) => ActivityEntry(
    // Unknown types (e.g. from an older version) safely become "opened".
    type: ActivityType.values.firstWhere(
      (type) => type.name == json['type'],
      orElse: () => ActivityType.opened,
    ),
    bookId: json['bookId'] as String? ?? '',
    bookTitle: json['bookTitle'] as String? ?? 'Unknown book',
    time: DateTime.tryParse(json['time'] as String? ?? '') ?? DateTime.now(),
  );
}
