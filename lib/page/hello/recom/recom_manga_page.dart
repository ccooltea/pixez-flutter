import 'package:material_ui/material_ui.dart';
import 'package:pixez/i18n.dart';
import 'package:pixez/lighting/lighting_page.dart';
import 'package:pixez/lighting/lighting_store.dart';
import 'package:pixez/network/api_client.dart';
import 'package:pixez/page/search/bookmark_count_filter.dart';
import 'package:pixez/page/search/bookmark_count_filter_widget.dart';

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

  void _showFilterSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(8.0)),
      ),
      builder: (context) => BookmarkCountFilterSheet(
        initialFilter: _bookmarkFilter,
        onApply: (filter) {
          setState(() {
            _bookmarkFilter = filter;
          });
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(I18n.of(context).manga),
        actions: [
          IconButton(
            icon: Icon(
              _bookmarkFilter.isActive
                  ? Icons.filter_alt
                  : Icons.filter_alt_outlined,
              color: _bookmarkFilter.isActive ? colorScheme.primary : null,
            ),
            onPressed: () => _showFilterSheet(context),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_bookmarkFilter.isActive)
            BookmarkCountFilterChip(
              filter: _bookmarkFilter,
              padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 4.0),
              onTap: () => _showFilterSheet(context),
              onClear: () {
                setState(() {
                  _bookmarkFilter = BookmarkCountFilter.none;
                });
              },
            ),
          Expanded(
            child: LightingList(
              source: _source,
              filterKey: _bookmarkFilter,
              autoFetchWhenFiltered: _bookmarkFilter.isActive,
              filter: (illust) => _bookmarkFilter.matches(illust.totalBookmarks),
            ),
          ),
        ],
      ),
    );
  }
}
