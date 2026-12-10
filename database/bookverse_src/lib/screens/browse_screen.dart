import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../mock/mock_books.dart';
import '../providers/book_store.dart';
import '../widgets/book_card.dart';
import '../widgets/bookverse_widgets.dart';

/// The full catalogue with search, category filter and sorting.
/// The search text, category and sort order are kept in BookStore so the
/// Home screen can open this tab with a search already filled in.
class BrowseScreen extends StatelessWidget {
  const BrowseScreen({super.key});

  @override
  Widget build(BuildContext context) => Consumer<BookStore>(
    builder: (context, store, child) {
      final results = store.filteredBooks;
      final categoryLabel = store.browseCategory == BookStore.allCategories
          ? 'all categories'
          : store.browseCategory;
      return Scaffold(
        appBar: AppBar(
          title: const Text('Browse Books'),
          actions: [
            PopupMenuButton<SortOption>(
              tooltip: 'Sort books',
              initialValue: store.sortOption,
              onSelected: store.setSortOption,
              itemBuilder: (context) => [
                for (final option in SortOption.values)
                  PopupMenuItem(value: option, child: Text(option.label)),
              ],
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    const Icon(Icons.sort_rounded, size: 20),
                    const SizedBox(width: 6),
                    Text(
                      store.sortOption.label,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        body: PageBody(
          maxWidth: 1300,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                // The key changes when Home opens Browse with a new search,
                // which rebuilds this field with the new starting text.
                child: TextFormField(
                  key: ValueKey(store.browseVersion),
                  initialValue: store.browseQuery,
                  onChanged: store.setBrowseQuery,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Search title, author, category or theme',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: store.browseQuery.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            onPressed: () => store.openBrowse(
                              category: store.browseCategory,
                            ),
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                ),
              ),
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    for (final category in [
                      BookStore.allCategories,
                      ...store.categories,
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(category),
                          avatar: category == BookStore.allCategories
                              ? null
                              : Icon(
                                  MockBooks.categoryIcons[category],
                                  size: 16,
                                  color: BvColors.navy,
                                ),
                          showCheckmark: false,
                          selected: store.browseCategory == category,
                          onSelected: (_) => store.setBrowseCategory(category),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Text(
                  'Showing ${results.length} of ${store.books.length} books in $categoryLabel',
                  style: const TextStyle(
                    color: BvColors.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Expanded(
                child: results.isEmpty
                    ? EmptyState(
                        icon: Icons.search_off_rounded,
                        title: 'No books found',
                        message:
                            'Try a different title, author or category — or clear the filters.',
                        actionLabel: 'Clear filters',
                        onAction: () => store.openBrowse(),
                      )
                    : BookGrid(books: results),
              ),
            ],
          ),
        ),
      );
    },
  );
}
