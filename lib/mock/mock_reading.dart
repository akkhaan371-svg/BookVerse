import '../core/format.dart';
import '../models/book.dart';

/// One page on the Start Reading screen.
class ReadingPage {
  const ReadingPage({required this.heading, required this.text, this.isArabic = false});
  final String heading;
  final String text;

  /// Arabic pages are shown right-to-left in a larger font.
  final bool isArabic;
}

/// Reading samples used by the Start Reading screen.
///
/// Only short opening passages from public-domain works are included.
/// Every other book gets a clearly labelled BookVerse demo preview that is
/// written from the catalogue summary — never the real book's text.
abstract final class MockReading {
  /// Opening lines of public-domain classics, keyed by book ID.
  static const Map<String, List<String>> publicDomainOpenings = {
    'BV001': [
      'It is a truth universally acknowledged, that a single man in possession of a good fortune, must be in want of a wife.',
      'However little known the feelings or views of such a man may be on his first entering a neighbourhood, this truth is so well fixed in the minds of the surrounding families, that he is considered the rightful property of some one or other of their daughters.',
    ],
    'BV002': [
      'There was no possibility of taking a walk that day. We had been wandering, indeed, in the leafless shrubbery an hour in the morning; but since dinner (Mrs. Reed, when there was no company, dined early) the cold winter wind had brought with it clouds so sombre, and a rain so penetrating, that further out-door exercise was now out of the question.',
    ],
    'BV004': [
      "My father's family name being Pirrip, and my Christian name Philip, my infant tongue could make of both names nothing longer or more explicit than Pip. So, I called myself Pip, and came to be called Pip.",
    ],
    'BV005': [
      'Happy families are all alike; every unhappy family is unhappy in its own way.',
      "Everything was in confusion in the Oblonskys' house.",
    ],
    'BV006': [
      "In my younger and more vulnerable years my father gave me some advice that I've been turning over in my mind ever since.",
      '"Whenever you feel like criticizing any one," he told me, "just remember that all the people in this world haven\'t had the advantages that you\'ve had."',
    ],
    'BV027': [
      'Emma Woodhouse, handsome, clever, and rich, with a comfortable home and happy disposition, seemed to unite some of the best blessings of existence; and had lived nearly twenty-one years in the world with very little to distress or vex her.',
    ],
    'BV026': [
      'The family of Dashwood had long been settled in Sussex.',
    ],
    'BV013': [
      'Mr. Sherlock Holmes, who was usually very late in the mornings, save upon those not infrequent occasions when he was up all night, was seated at the breakfast table.',
    ],
    'BV032': [
      "Dorothy lived in the midst of the great Kansas prairies, with Uncle Henry, who was a farmer, and Aunt Em, who was the farmer's wife.",
    ],
    'BV037': [
      'You will rejoice to hear that no disaster has accompanied the commencement of an enterprise which you have regarded with such evil forebodings.',
    ],
    'BV038': [
      'The Time Traveller (for so it will be convenient to speak of him) was expounding a recondite matter to us. His grey eyes shone and twinkled, and his usually pale face was flushed and animated.',
    ],
    'BV039': [
      "No one would have believed in the last years of the nineteenth century that this world was being watched keenly and closely by intelligences greater than man's and yet as mortal as his own.",
    ],
    'BV103': [
      "When on board H.M.S. 'Beagle,' as naturalist, I was much struck with certain facts in the distribution of the inhabitants of South America, and in the geological relations of the present to the past inhabitants of that continent.",
    ],
    'BV145': [
      'The greatest improvement in the productive powers of labour, and the greatest part of the skill, dexterity, and judgment with which it is anywhere directed, or applied, seem to have been the effects of the division of labour.',
    ],
    'BV154': [
      'I celebrate myself, and sing myself,\nAnd what I assume you shall assume,\nFor every atom belonging to me as good belongs to you.',
    ],
    'BV157': [
      'Alice was beginning to get very tired of sitting by her sister on the bank, and of having nothing to do: once or twice she had peeped into the book her sister was reading, but it had no pictures or conversations in it, "and what is the use of a book," thought Alice "without pictures or conversations?"',
    ],
    'BV158': [
      'Once upon a time there were four little Rabbits, and their names were— Flopsy, Mopsy, Cotton-tail, and Peter.',
      'They lived with their Mother in a sand-bank, underneath the root of a very big fir-tree.',
    ],
    'BV177': [
      'Mr. Phileas Fogg lived, in 1872, at No. 7, Saville Row, Burlington Gardens, the house in which Sheridan died in 1814.',
    ],
  };
  /// Surah Al-Fatiha (Quran 1:1–7) in Arabic. Verify against tanzil.net or
  /// quran.com before a public release.
  static const String alFatihaArabic =
      'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ ﴿١﴾\n'
      'الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ ﴿٢﴾\n'
      'الرَّحْمَٰنِ الرَّحِيمِ ﴿٣﴾\n'
      'مَالِكِ يَوْمِ الدِّينِ ﴿٤﴾\n'
      'إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ ﴿٥﴾\n'
      'اهْدِنَا الصِّرَاطَ الْمُسْتَقِيمَ ﴿٦﴾\n'
      'صِرَاطَ الَّذِينَ أَنْعَمْتَ عَلَيْهِمْ غَيْرِ الْمَغْضُوبِ عَلَيْهِمْ وَلَا الضَّالِّينَ ﴿٧﴾';

  /// English meaning of Al-Fatiha by M. M. Pickthall (1930, public domain).
  static const String alFatihaPickthall =
      '1. In the name of Allah, the Beneficent, the Merciful.\n'
      '2. Praise be to Allah, Lord of the Worlds,\n'
      '3. The Beneficent, the Merciful.\n'
      '4. Owner of the Day of Judgment,\n'
      '5. Thee (alone) we worship; Thee (alone) we ask for help.\n'
      '6. Show us the straight path,\n'
      '7. The path of those whom Thou hast favoured; Not (the path) of those '
      'who earn Thine anger nor of those who go astray.';

  /// Builds the pages for any book. Returns an empty list for order-only
  /// books, so the reading screen can show a "no preview" message.
  static List<ReadingPage> pagesFor(Book book) {
    if (!book.canRead) return [];

    if (book.isQuran) {
      return [
        const ReadingPage(heading: 'Surah Al-Fatiha · The Opening', text: alFatihaArabic, isArabic: true),
        const ReadingPage(heading: 'Meaning in English (Pickthall, 1930)', text: alFatihaPickthall),
        ReadingPage(
          heading: 'About this edition',
          text: '${book.summary}\n\nThis preview shows only Surah Al-Fatiha, the first chapter of '
              'the Quran, as a respectful sample. Arabic text: Uthmani script. English meaning: '
              'Marmaduke Pickthall (1930, public domain). Please handle the full Mushaf with care '
              'and consult a printed copy or a trusted source such as tanzil.net for complete study.',
        ),
      ];
    }

    final opening = publicDomainOpenings[book.id];
    if (opening != null) {
      return [
        for (final paragraph in opening) ReadingPage(heading: 'Opening lines', text: paragraph),
        ReadingPage(heading: 'About this book', text: book.summary),
        ReadingPage(
          heading: 'Keep reading',
          text: '“${book.title}” is in the public domain, so the complete text is freely '
              'available from public-domain libraries such as Project Gutenberg.\n\n'
              'Prefer paper? Order a printed copy from BookVerse for ${usd(book.price)}.',
        ),
      ];
    }

    // Every other book gets an honest, clearly labelled demo preview.
    return [
      ReadingPage(
        heading: 'About this preview',
        text: 'This is a BookVerse demo preview written for a student project. '
            'It is not text from “${book.title}”.\n\n${book.summary}',
      ),
      ReadingPage(
        heading: 'Themes you will explore',
        text: '${book.title} by ${book.author} explores ${book.tags.join(', ').toLowerCase()}. '
            'Readers who enjoy ${book.category.toLowerCase()} often pick it as a next read.\n\n'
            'Available language(s): ${book.languages.join(', ')}.',
      ),
      const ReadingPage(
        heading: 'Reading tips',
        text: '• Set a small daily goal, such as 15 minutes or 10 pages.\n'
            '• Write down one idea, quote or question from each chapter.\n'
            '• Talk about what you read — explaining an idea helps you remember it.\n'
            '• Save the book to My Shelf so you can find it again quickly.',
      ),
      ReadingPage(
        heading: 'Continue with a printed copy',
        text: 'You have reached the end of the BookVerse preview.\n\n'
            'Order a printed copy for ${usd(book.price)} from the book page. '
            'BookVerse orders are demo orders: no payment is taken and nothing is shipped.',
      ),
    ];
  }
}
