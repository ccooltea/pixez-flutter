import 'package:bot_toast/bot_toast.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixez/er/leader.dart';
import 'package:pixez/er/prefer.dart';
import 'package:pixez/i18n.dart';
import 'package:pixez/lighting/lighting_store.dart';
import 'package:pixez/network/api_client.dart';
import 'package:pixez/page/novel/component/novel_lighting_list.dart';
import 'package:pixez/page/novel/search/novel_search_page.dart';
import 'package:pixez/page/novel/search/novel_text_length_filter.dart';
import 'package:pixez/page/novel/search/novel_text_length_filter_widget.dart';
import 'package:pixez/page/search/bookmark_count_filter.dart';
import 'package:pixez/page/search/bookmark_count_filter_widget.dart';
import 'package:pixez/page/search/tag_keyword_block_filter.dart';
import 'package:pixez/page/search/tag_keyword_block_filter_widget.dart';
import 'package:pixez/store/account_store.dart';

enum SearchDatePreset { none, day1, week1, month1, month6, year1, custom }

class NovelResultList extends ConsumerStatefulWidget {
  final String word;

  const NovelResultList({Key? key, required this.word}) : super(key: key);

  @override
  _NovelResultListState createState() => _NovelResultListState();
}

class _NovelResultListState extends ConsumerState<NovelResultList> {
  static const String _prefPrefix = 'novel_search_result_';
  static const String _searchTargetKey = '${_prefPrefix}_search_target';
  static const String _searchSortKey = '${_prefPrefix}_search_sort';
  static const String _bookmarkMinKey = '${_prefPrefix}_bookmark_min';
  static const String _bookmarkMaxKey = '${_prefPrefix}_bookmark_max';
  static const String _textLengthMinKey = '${_prefPrefix}_text_length_min';
  static const String _textLengthMaxKey = '${_prefPrefix}_text_length_max';
  static const String _blockedKeywordsKey =
      '${_prefPrefix}_blocked_tag_keywords';
  static const String _rememberKey =
      'novel_search_result_record_remember_current_selection';

  List<int> starNum = [
    0,
    100,
    250,
    500,
    1000,
    5000,
    7500,
    10000,
    20000,
    30000,
    50000,
    100000,
  ];

  final sort = ["date_desc", "date_asc", "popular_desc"];
  static List<String> search_target = [
    "partial_match_for_tags",
    "exact_match_for_tags",
    "text",
    "keyword",
  ];
  String searchTarget = search_target[0];
  String selectSort = "date_desc";
  int selectStarNum = 0;
  BookmarkCountFilter bookmarkFilter = BookmarkCountFilter.none;
  NovelTextLengthFilter textLengthFilter = NovelTextLengthFilter.none;
  TagKeywordBlockFilter tagBlockFilter = TagKeywordBlockFilter.none;
  bool recordRememberCurrentSelection = false;
  late ApiForceSource futureGet;
  late FutureGet _listFutureGet;
  var _starValue = 0;
  DateTimeRange? _dateTimeRange;

  @override
  void initState() {
    _initPreferences();
    _changeQueryParams();
    super.initState();
  }

  void _initPreferences() {
    recordRememberCurrentSelection = Prefer.getBool(_rememberKey) ?? false;
    if (recordRememberCurrentSelection) {
      final savedTarget = Prefer.getString(_searchTargetKey);
      if (savedTarget != null && search_target.contains(savedTarget)) {
        searchTarget = savedTarget;
      }
      final savedSort = Prefer.getString(_searchSortKey);
      if (savedSort != null && sort.contains(savedSort)) {
        selectSort = savedSort;
      }
      bookmarkFilter = BookmarkCountFilter.normalized(
        min: Prefer.getInt(_bookmarkMinKey),
        max: Prefer.getInt(_bookmarkMaxKey),
      );
      textLengthFilter = NovelTextLengthFilter.normalized(
        min: Prefer.getInt(_textLengthMinKey),
        max: Prefer.getInt(_textLengthMaxKey),
      );
      tagBlockFilter = TagKeywordBlockFilter.normalized(
        Prefer.getStringList(_blockedKeywordsKey) ?? const [],
      );
    }
  }

  Future<void> record() async {
    await Prefer.setString(_searchTargetKey, searchTarget);
    await Prefer.setString(_searchSortKey, selectSort);
    if (bookmarkFilter.min != null) {
      await Prefer.setInt(_bookmarkMinKey, bookmarkFilter.min!);
    } else {
      await Prefer.remove(_bookmarkMinKey);
    }
    if (bookmarkFilter.max != null) {
      await Prefer.setInt(_bookmarkMaxKey, bookmarkFilter.max!);
    } else {
      await Prefer.remove(_bookmarkMaxKey);
    }
    if (textLengthFilter.min != null) {
      await Prefer.setInt(_textLengthMinKey, textLengthFilter.min!);
    } else {
      await Prefer.remove(_textLengthMinKey);
    }
    if (textLengthFilter.max != null) {
      await Prefer.setInt(_textLengthMaxKey, textLengthFilter.max!);
    } else {
      await Prefer.remove(_textLengthMaxKey);
    }
    if (tagBlockFilter.isActive) {
      await Prefer.setStringList(_blockedKeywordsKey, tagBlockFilter.keywords);
    } else {
      await Prefer.remove(_blockedKeywordsKey);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasClientFilter =
        bookmarkFilter.isActive ||
        textLengthFilter.isActive ||
        tagBlockFilter.isActive;
    return Container(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              InkWell(
                onTap: () {
                  Leader.push(
                    context,
                    NovelSearchPage(initialQuery: widget.word),
                  );
                },
                child: Container(
                  width: MediaQuery.of(context).size.width * 2 / 3,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: EdgeInsets.only(left: 16.0),
                      child: Text(widget.word, textAlign: TextAlign.center),
                    ),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: Row(
                  children: [
                    _buildDateRangeButton(),
                    _buildStar(),
                    IconButton(
                      icon: Icon(
                        hasClientFilter
                            ? Icons.filter_alt
                            : Icons.filter_alt_outlined,
                        color: hasClientFilter ? colorScheme.primary : null,
                      ),
                      onPressed: () {
                        _buildShowBottomSheet(context);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (hasClientFilter)
            ActiveClientFilterBar(
              bookmarkFilter: bookmarkFilter,
              tagBlockFilter: tagBlockFilter,
              extraChips: [
                if (textLengthFilter.isActive)
                  NovelTextLengthFilterChip(
                    filter: textLengthFilter,
                    onTap: () => _buildShowBottomSheet(context),
                    onClear: () {
                      setState(() {
                        textLengthFilter = NovelTextLengthFilter.none;
                      });
                      if (recordRememberCurrentSelection) {
                        record();
                      }
                    },
                  ),
              ],
              onTap: () => _buildShowBottomSheet(context),
              onClearBookmark: () {
                setState(() {
                  bookmarkFilter = BookmarkCountFilter.none;
                });
                if (recordRememberCurrentSelection) {
                  record();
                }
              },
              onClearTagBlock: () {
                setState(() {
                  tagBlockFilter = TagKeywordBlockFilter.none;
                });
                if (recordRememberCurrentSelection) {
                  record();
                }
              },
            ),
          Expanded(
            child: NovelLightingList(
              futureGet: _listFutureGet,
              filterKey: (bookmarkFilter, tagBlockFilter, textLengthFilter),
              autoFetchWhenFiltered: hasClientFilter,
              filter: (novel) =>
                  bookmarkFilter.matches(novel.totalBookmarks) &&
                  textLengthFilter.matches(novel.textLength) &&
                  tagBlockFilter.allowsTags(
                    novel.tags.map(
                      (t) => (name: t.name, translatedName: t.translatedName),
                    ),
                  ),
            ),
          ),
        ],
      ),
    );
  }

  String _getDatePresetLabel(BuildContext context, SearchDatePreset preset) {
    return switch (preset) {
      SearchDatePreset.none => I18n.of(context).date_preset_none,
      SearchDatePreset.day1 => I18n.of(context).date_preset_1day,
      SearchDatePreset.week1 => I18n.of(context).date_preset_1week,
      SearchDatePreset.month1 => I18n.of(context).date_preset_1month,
      SearchDatePreset.month6 => I18n.of(context).date_preset_6months,
      SearchDatePreset.year1 => I18n.of(context).date_preset_1year,
      SearchDatePreset.custom => I18n.of(context).date_preset_custom,
    };
  }

  Widget _buildDateRangeButton() {
    return PopupMenuButton<SearchDatePreset>(
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Icon(
          Icons.date_range,
          color: _dateTimeRange != null
              ? Theme.of(context).colorScheme.primary
              : null,
        ),
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16.0)),
      ),
      onSelected: (preset) {
        if (preset == SearchDatePreset.custom) {
          _buildShowDateRange(context);
          return;
        }
        final now = DateTime.now();
        setState(() {
          _dateTimeRange = switch (preset) {
            SearchDatePreset.none => null,
            SearchDatePreset.day1 => DateTimeRange(
              start: now.subtract(const Duration(days: 1)),
              end: now,
            ),
            SearchDatePreset.week1 => DateTimeRange(
              start: now.subtract(const Duration(days: 7)),
              end: now,
            ),
            SearchDatePreset.month1 => DateTimeRange(
              start: now.subtract(const Duration(days: 30)),
              end: now,
            ),
            SearchDatePreset.month6 => DateTimeRange(
              start: now.subtract(const Duration(days: 180)),
              end: now,
            ),
            SearchDatePreset.year1 => DateTimeRange(
              start: now.subtract(const Duration(days: 365)),
              end: now,
            ),
            SearchDatePreset.custom => _dateTimeRange,
          };
          _changeQueryParams();
        });
      },
      itemBuilder: (context) {
        return SearchDatePreset.values.map((preset) {
          return PopupMenuItem<SearchDatePreset>(
            value: preset,
            child: Text(_getDatePresetLabel(context, preset)),
          );
        }).toList();
      },
    );
  }

  Future _buildShowDateRange(BuildContext context) async {
    DateTimeRange? dateTimeRange = await showDateRangePicker(
      context: context,
      initialDateRange: _dateTimeRange,
      firstDate: DateTime.fromMillisecondsSinceEpoch(
        DateTime.now().millisecondsSinceEpoch - (24 * 60 * 60 * 365 * 1000 * 8),
      ),
      lastDate: DateTime.now(),
    );
    if (dateTimeRange != null) {
      _dateTimeRange = dateTimeRange;
      setState(() {
        _changeQueryParams();
      });
    }
  }

  _changeQueryParams() {
    if (_starValue == 0) {
      futureGet = ApiForceSource(
        futureGet: (bool e) => apiClient.getSearchNovel(
          widget.word,
          search_target: searchTarget,
          sort: selectSort,
          start_date: _dateTimeRange?.start,
          end_date: _dateTimeRange?.end,
        ),
      );
    } else {
      futureGet = ApiForceSource(
        futureGet: (bool e) => apiClient.getSearchNovel(
          '${widget.word} ${_starValue}users入り',
          search_target: searchTarget,
          sort: selectSort,
          start_date: _dateTimeRange?.start,
          end_date: _dateTimeRange?.end,
        ),
      );
    }
    _listFutureGet = () => futureGet.fetch(false);
  }

  void _buildShowBottomSheet(BuildContext context) {
    var shouldRefetch = false;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(8.0)),
      ),
      builder: (context) {
        return NovelResultSortWidget(
          searchTarget: searchTarget,
          selectSort: selectSort,
          bookmarkFilter: bookmarkFilter,
          textLengthFilter: textLengthFilter,
          tagBlockFilter: tagBlockFilter,
          onStateChange:
              ({
                required String searchTarget,
                required String selectSort,
                required BookmarkCountFilter bookmarkFilter,
                required NovelTextLengthFilter textLengthFilter,
                required TagKeywordBlockFilter tagBlockFilter,
                required bool recordRememberCurrentSelection,
              }) {
                shouldRefetch =
                    this.searchTarget != searchTarget ||
                    this.selectSort != selectSort;
                setState(() {
                  this.searchTarget = searchTarget;
                  this.selectSort = selectSort;
                  this.bookmarkFilter = bookmarkFilter;
                  this.textLengthFilter = textLengthFilter;
                  this.tagBlockFilter = tagBlockFilter;
                  this.recordRememberCurrentSelection =
                      recordRememberCurrentSelection;
                });
                if (recordRememberCurrentSelection) {
                  record();
                }
              },
          onApply: () {
            if (shouldRefetch) {
              setState(() {
                _changeQueryParams();
              });
            }
          },
        );
      },
    );
  }

  Widget _buildStar() {
    return PopupMenuButton(
      initialValue: _starValue,
      child: Icon(Icons.sort),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16.0)),
      ),
      itemBuilder: (context) {
        return starNum.map((int value) {
          if (value > 0) {
            return PopupMenuItem(
              value: value,
              child: Text("${value} users入り"),
              onTap: () {
                setState(() {
                  _starValue = value;
                  _changeQueryParams();
                });
              },
            );
          } else {
            return PopupMenuItem(
              value: value,
              child: Text("Default"),
              onTap: () {
                setState(() {
                  _starValue = value;
                  _changeQueryParams();
                });
              },
            );
          }
        }).toList();
      },
    );
  }
}

class NovelResultSortWidget extends ConsumerStatefulWidget {
  final String searchTarget;
  final String selectSort;
  final BookmarkCountFilter bookmarkFilter;
  final NovelTextLengthFilter textLengthFilter;
  final TagKeywordBlockFilter tagBlockFilter;
  final Function({
    required String searchTarget,
    required String selectSort,
    required BookmarkCountFilter bookmarkFilter,
    required NovelTextLengthFilter textLengthFilter,
    required TagKeywordBlockFilter tagBlockFilter,
    required bool recordRememberCurrentSelection,
  })
  onStateChange;
  final VoidCallback onApply;

  const NovelResultSortWidget({
    super.key,
    required this.searchTarget,
    required this.selectSort,
    required this.bookmarkFilter,
    required this.textLengthFilter,
    required this.tagBlockFilter,
    required this.onStateChange,
    required this.onApply,
  });

  @override
  ConsumerState<NovelResultSortWidget> createState() =>
      _NovelResultSortWidgetState();
}

class _NovelResultSortWidgetState extends ConsumerState<NovelResultSortWidget> {
  static const List<String> _sortOptions = [
    "date_desc",
    "date_asc",
    "popular_desc",
  ];
  static const List<String> _searchTargetOptions = [
    "partial_match_for_tags",
    "exact_match_for_tags",
    "text",
    "keyword",
  ];
  static const String _rememberKey =
      'novel_search_result_record_remember_current_selection';

  late String searchTarget = widget.searchTarget;
  late String selectSort = widget.selectSort;
  late BookmarkCountFilter bookmarkFilter = widget.bookmarkFilter;
  late NovelTextLengthFilter textLengthFilter = widget.textLengthFilter;
  late TagKeywordBlockFilter tagBlockFilter = widget.tagBlockFilter;
  late final TextEditingController _minBookmarkController;
  late final TextEditingController _maxBookmarkController;
  late final TextEditingController _minTextLengthController;
  late final TextEditingController _maxTextLengthController;
  late final TextEditingController _tagKeywordController;
  bool recordRememberCurrentSelection = false;

  @override
  void initState() {
    super.initState();
    _minBookmarkController = TextEditingController(
      text: widget.bookmarkFilter.min?.toString() ?? '',
    );
    _maxBookmarkController = TextEditingController(
      text: widget.bookmarkFilter.max?.toString() ?? '',
    );
    _minTextLengthController = TextEditingController(
      text: widget.textLengthFilter.min?.toString() ?? '',
    );
    _maxTextLengthController = TextEditingController(
      text: widget.textLengthFilter.max?.toString() ?? '',
    );
    _tagKeywordController = TextEditingController();
    recordRememberCurrentSelection = Prefer.getBool(_rememberKey) ?? false;
  }

  @override
  void dispose() {
    _minBookmarkController.dispose();
    _maxBookmarkController.dispose();
    _minTextLengthController.dispose();
    _maxTextLengthController.dispose();
    _tagKeywordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: mediaQuery.viewInsets.bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: mediaQuery.size.height * 0.85),
          child: SizedBox(
            width: mediaQuery.size.width,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      TextButton(
                        onPressed: () {},
                        child: Text(
                          I18n.of(context).filter,
                          style: TextStyle(color: colorScheme.secondary),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          final normalizedFilter =
                              BookmarkCountFilter.normalized(
                                min: BookmarkCountFilter.parseInput(
                                  _minBookmarkController.text,
                                ),
                                max: BookmarkCountFilter.parseInput(
                                  _maxBookmarkController.text,
                                ),
                              );
                          final normalizedTextLengthFilter =
                              NovelTextLengthFilter.normalized(
                                min: NovelTextLengthFilter.parseInput(
                                  _minTextLengthController.text,
                                ),
                                max: NovelTextLengthFilter.parseInput(
                                  _maxTextLengthController.text,
                                ),
                              );
                          final mergedTagBlockFilter = tagBlockFilter
                              .addFromInput(_tagKeywordController.text);
                          widget.onStateChange(
                            searchTarget: searchTarget,
                            selectSort: selectSort,
                            bookmarkFilter: normalizedFilter,
                            textLengthFilter: normalizedTextLengthFilter,
                            tagBlockFilter: mergedTagBlockFilter,
                            recordRememberCurrentSelection:
                                recordRememberCurrentSelection,
                          );
                          widget.onApply();
                          Navigator.of(context).pop();
                        },
                        child: Text(
                          I18n.of(context).apply,
                          style: TextStyle(color: colorScheme.secondary),
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: SizedBox(
                      width: double.infinity,
                      child: CupertinoSlidingSegmentedControl<int>(
                        groupValue: _searchTargetOptions.indexOf(searchTarget),
                        children: <int, Widget>{
                          0: Text(
                            I18n.of(context).partial_match_for_tag,
                            maxLines: 1,
                          ),
                          1: Text(
                            I18n.of(context).exact_match_for_tag,
                            maxLines: 1,
                          ),
                          2: Text(I18n.of(context).text, maxLines: 1),
                          3: Text(I18n.of(context).key_word, maxLines: 1),
                        },
                        onValueChanged: (int? index) {
                          if (index == null) return;
                          setState(() {
                            searchTarget = _searchTargetOptions[index];
                          });
                        },
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: SizedBox(
                      width: double.infinity,
                      child: CupertinoSlidingSegmentedControl<int>(
                        groupValue: _sortOptions.indexOf(selectSort),
                        children: <int, Widget>{
                          0: Text(I18n.of(context).date_desc, maxLines: 1),
                          1: Text(I18n.of(context).date_asc, maxLines: 1),
                          2: Text(I18n.of(context).popular_desc, maxLines: 1),
                        },
                        onValueChanged: (int? index) {
                          if (index == null) return;
                          final account = ref.read(accountStoreProvider).now;
                          if (account != null && index == 2) {
                            if (account.isPremium == 0) {
                              BotToast.showText(text: 'not premium');
                              Navigator.of(context).pop();
                              return;
                            }
                          }
                          setState(() {
                            selectSort = _sortOptions[index];
                          });
                        },
                      ),
                    ),
                  ),
                  BookmarkCountFilterSection(
                    filter: bookmarkFilter,
                    minController: _minBookmarkController,
                    maxController: _maxBookmarkController,
                    onChanged: (value) {
                      setState(() {
                        bookmarkFilter = value;
                      });
                    },
                  ),
                  NovelTextLengthFilterSection(
                    filter: textLengthFilter,
                    minController: _minTextLengthController,
                    maxController: _maxTextLengthController,
                    onChanged: (value) {
                      setState(() {
                        textLengthFilter = value;
                      });
                    },
                  ),
                  TagKeywordBlockFilterSection(
                    filter: tagBlockFilter,
                    controller: _tagKeywordController,
                    onChanged: (value) {
                      setState(() {
                        tagBlockFilter = value;
                      });
                    },
                  ),
                  SwitchListTile(
                    value: recordRememberCurrentSelection,
                    onChanged: (v) async {
                      await Prefer.setBool(_rememberKey, v);
                      setState(() {
                        recordRememberCurrentSelection = v;
                      });
                    },
                    title: Text(I18n.of(context).remember_current_selections),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
