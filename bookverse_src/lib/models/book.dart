/// How a reader can use a book inside BookVerse.
///
/// This is an "enhanced enum": every value carries its own label and
/// description, so the UI never has to repeat these strings.
enum BookAccess {
  free(
    'Free to read',
    'Public-domain or openly licensed title — the reading sample is free.',
  ),
  preview(
    'Preview available',
    'Read a short BookVerse preview, then order a printed copy.',
  ),
  orderOnly(
    'Order only',
    'No in-app preview for this title — order a printed copy.',
  );

  const BookAccess(this.label, this.description);
  final String label;
  final String description;
}

/// One book in the catalogue. All fields are final, so a Book never changes
/// after it is created (the catalogue in lib/mock/mock_books.dart is const).
class Book {
  const Book({
    required this.id,
    required this.title,
    required this.author,
    required this.category,
    required this.cover,
    required this.summary,
    required this.languages,
    required this.tags,
    required this.price,
    required this.access,
    this.featured = false,
  });

  final String id;
  final String title;
  final String author;
  final String category;

  /// A local asset path (assets/covers/bv001.jpg) or an https:// image URL.
  final String cover;
  final String summary;
  final List<String> languages;
  final List<String> tags;

  /// Demo price of a printed copy, in US dollars.
  final double price;
  final BookAccess access;
  final bool featured;

  /// Books marked "order only" have no reading sample.
  bool get canRead => access != BookAccess.orderOnly;
  bool get isQuran => category == 'Quran';
}
