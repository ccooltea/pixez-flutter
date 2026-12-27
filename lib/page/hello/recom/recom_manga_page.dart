import 'package:material_ui/material_ui.dart';
import 'package:pixez/i18n.dart';
import 'package:pixez/lighting/lighting_page.dart';
import 'package:pixez/lighting/lighting_store.dart';
import 'package:pixez/network/api_client.dart';
import 'package:pixez/page/search/bookmark_count_filter.dart';
import 'package:pixez/page/search/bookmark_count_filter_widget.dart';
import 'package:pixez/page/search/tag_keyword_block_filter.dart';

class RecomMangaPage extends StatefulWidget {
  const RecomMangaPage({Key? key}) : super(key: key);

  @override
  State<RecomMangaPage> createState() => _RecomMangaPageState();
}

class _RecomMangaPageState extends State<RecomMangaPage> {
  late final ApiForceSource _source = ApiForceSource(
    futureGet: (bool e) => apiClient.getMangaRecommend(),
  );
  BookmarkCountFilter _bookmarkFilter = BookmarkCountFilter.none;
  TagKeywordBlockFilter _tagBlockFilter = TagKeywordBlockFilter.none;

  void _showFilterSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(8.0)),
      ),
      builder: (context) => ClientFilterSheet(
        initialBookmarkFilter: _bookmarkFilter,
        initialTagBlockFilter: _tagBlockFilter,
        onApply: (bookmarkFilter, tagBlockFilter) {
          setState(() {
            _bookmarkFilter = bookmarkFilter;
            _tagBlockFilter = tagBlockFilter;
          });
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasClientFilter =
        _bookmarkFilter.isActive || _tagBlockFilter.isActive;
    return Scaffold(
      appBar: AppBar(
        title: Text(I18n.of(context).manga),
        actions: [
          IconButton(
            icon: Icon(
              hasClientFilter ? Icons.filter_alt : Icons.filter_alt_outlined,
              color: hasClientFilter ? colorScheme.primary : null,
            ),
            onPressed: () => _showFilterSheet(context),
          ),
        ],
      ),
      body: Column(
        children: [
          if (hasClientFilter)
            ActiveClientFilterBar(
              bookmarkFilter: _bookmarkFilter,
              tagBlockFilter: _tagBlockFilter,
              padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 4.0),
              onTap: () => _showFilterSheet(context),
              onClearBookmark: () {
                setState(() {
                  _bookmarkFilter = BookmarkCountFilter.none;
                });
              },
              onClearTagBlock: () {
                setState(() {
                  _tagBlockFilter = TagKeywordBlockFilter.none;
                });
              },
            ),
          Expanded(
            child: LightingList(
              source: _source,
              filterKey: (_bookmarkFilter, _tagBlockFilter),
              autoFetchWhenFiltered: hasClientFilter,
              filter: (illust) =>
                  _bookmarkFilter.matches(illust.totalBookmarks) &&
                  _tagBlockFilter.allowsTags(
                    illust.tags.map(
                      (t) => (name: t.name, translatedName: t.translatedName),
                    ),
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
