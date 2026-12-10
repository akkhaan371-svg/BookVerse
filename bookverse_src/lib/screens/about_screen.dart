import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../mock/mock_books.dart';
import '../widgets/bookverse_widgets.dart';

/// A small page explaining BookVerse and which parts are simulations.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const features = [
    'Search by title, author, category or theme, and filter by category',
    'Save books to My Shelf and track your reading progress',
    'Read public-domain openings, a Quran sample and BookVerse previews',
    'Order printed copies with a cart, checkout and order history',
    'Separate shelf, cart, orders and history for every demo account',
  ];

  static const simulations = [
    'Login and sign-up are local demo accounts — no Google or email verification.',
    'Payments and deliveries are simulated — no money is charged, nothing is shipped.',
    'Data is stored only on this device (shared_preferences), not in the cloud.',
    'Covers are BookVerse-designed images, not the publishers’ original artwork.',
    'Prices are demo prices in US dollars.',
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('About BookVerse')),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        PageBody(
          maxWidth: 760,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(child: BookVerseLogo(size: 64)),
              const SizedBox(height: 10),
              const Center(
                child: Text(
                  'Open a Book. Explore a Universe.',
                  style: TextStyle(
                    fontFamily: headingFont,
                    fontStyle: FontStyle.italic,
                    fontSize: 18,
                    color: Color(0xFF8A6A1F),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'BookVerse is an online books library built with Flutter and Dart as a '
                'Mobile Application Development student project. It brings together '
                '${MockBooks.all.length} books in ${MockBooks.categories.length} categories — '
                'from public-domain classics and the Quran and Hadith to programming, '
                'science, business and children’s stories.',
                style: const TextStyle(fontSize: 15.5, height: 1.6),
              ),
              const SectionTitle('What you can do'),
              for (final item in features)
                _Bullet(
                  text: item,
                  icon: Icons.check_circle_rounded,
                  color: BvColors.success,
                ),
              const SectionTitle('What is simulated'),
              for (final item in simulations)
                _Bullet(
                  text: item,
                  icon: Icons.info_rounded,
                  color: BvColors.gold,
                ),
              const SectionTitle('Credits'),
              const Text(
                'Headings use Playfair Display (SIL Open Font License). Public-domain '
                'openings come from works first published before 1929. The Quran sample '
                'shows Surah Al-Fatiha with M. M. Pickthall’s 1930 English meaning.',
                style: TextStyle(color: BvColors.muted, height: 1.5),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Bullet extends StatelessWidget {
  const _Bullet({required this.text, required this.icon, required this.color});
  final String text;
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 19, color: color),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: const TextStyle(height: 1.4))),
      ],
    ),
  );
}
