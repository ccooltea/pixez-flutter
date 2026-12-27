/*
 * Copyright (C) 2020. by perol_notsf, All rights reserved
 *
 * This program is free software: you can redistribute it and/or modify it under
 * the terms of the GNU General Public License as published by the Free Software
 * Foundation, either version 3 of the License, or (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful, but WITHOUT ANY
 * WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS
 * FOR A PARTICULAR PURPOSE.  See the GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License along with
 * this program. If not, see <http://www.gnu.org/licenses/>.
 *
 */

import 'package:easy_refresh/easy_refresh.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixez/component/pixez_default_header.dart';
import 'package:pixez/component/pixiv_image.dart';
import 'package:pixez/i18n.dart';
import 'package:pixez/lighting/lighting_store.dart';
import 'package:pixez/models/novel_recom_response.dart';
import 'package:pixez/page/novel/component/novel_bookmark_button.dart';
import 'package:pixez/page/novel/component/novel_lighting_store.dart';
import 'package:pixez/page/novel/user/novel_users_page.dart';
import 'package:pixez/page/novel/viewer/novel_viewer.dart';
import 'package:pixez/exts.dart';
import 'package:pixez/store/mute_store.dart';

class NovelLightingList extends ConsumerStatefulWidget {
  final FutureGet futureGet;
  final bool? isNested;
  final bool Function(Novel)? filter;
  final Object? filterKey;
  final bool autoFetchWhenFiltered;

  const NovelLightingList({
    Key? key,
    required this.futureGet,
    this.isNested,
    this.filter,
    this.filterKey,
    this.autoFetchWhenFiltered = false,
  }) : super(key: key);

  @override
  _NovelLightingListState createState() => _NovelLightingListState();
}

class _NovelLightingListState extends ConsumerState<NovelLightingList> {
  static const int _minFilteredItemsToFill = 6;
  static const int _loadMoreTargetDelta = 4;
  static const int _maxAutoFetchPagesPerBurst = 8;
  static const Duration _autoFetchStepDelay = Duration(milliseconds: 150);

  late EasyRefreshController _easyRefreshController;
  late final String _tag = '${identityHashCode(this)}';
  late bool _isNested;
  int _autoFetchEpoch = 0;
  int? _runningAutoFetchEpoch;
  Future<void>? _autoFetchTask;

  bool get _isAutoFetching => _runningAutoFetchEpoch == _autoFetchEpoch;

  NovelLightingStore get _store =>
      ref.read(novelLightingStoreProvider(_tag).notifier);
  NovelLightingState get _storeState =>
      ref.read(novelLightingStoreProvider(_tag));

  @override
  void initState() {
    _isNested = widget.isNested ?? false;
    _easyRefreshController = EasyRefreshController(
      controlFinishLoad: true,
      controlFinishRefresh: true,
    );
    super.initState();
    Future.microtask(() async {
      if (!mounted) return;
      final ok = await _store.bind(
        widget.futureGet,
        controller: _easyRefreshController,
      );
      if (ok && mounted) {
        _ensureFilteredItems(targetCount: _minFilteredItemsToFill);
      }
    });
  }

  @override
  void didUpdateWidget(NovelLightingList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.futureGet != widget.futureGet) {
      _autoFetchEpoch++;
      Future.microtask(() async {
        if (!mounted) return;
        final ok = await _store.bind(
          widget.futureGet,
          controller: _easyRefreshController,
        );
        if (ok && mounted) {
          _ensureFilteredItems(targetCount: _minFilteredItemsToFill);
        }
      });
    } else if (oldWidget.filterKey != widget.filterKey ||
        oldWidget.autoFetchWhenFiltered != widget.autoFetchWhenFiltered) {
      _autoFetchEpoch++;
      if (widget.autoFetchWhenFiltered &&
          widget.filter != null &&
          _storeState.novels.isNotEmpty) {
        Future.microtask(() {
          if (mounted) {
            _ensureFilteredItems(targetCount: _minFilteredItemsToFill);
          }
        });
      }
    }
  }

  @override
  void dispose() {
    _autoFetchEpoch++;
    _easyRefreshController.dispose();
    super.dispose();
  }

  List<Novel> _filteredNovels(NovelLightingState state) {
    return state.novels.where((element) {
      if (element.hateByUser()) return false;
      if (widget.filter != null && !widget.filter!(element)) {
        return false;
      }
      return true;
    }).toList();
  }

  void _ensureFilteredItems({required int targetCount}) {
    if (!widget.autoFetchWhenFiltered ||
        widget.filter == null ||
        !_store.hasMore ||
        _filteredNovels(_storeState).length >= targetCount) {
      return;
    }
    final epoch = ++_autoFetchEpoch;
    final previousTask = _autoFetchTask;
    _autoFetchTask = () async {
      if (previousTask != null) {
        await previousTask;
      }
      if (!mounted ||
          epoch != _autoFetchEpoch ||
          !widget.autoFetchWhenFiltered ||
          !_store.hasMore) {
        return;
      }
      if (_filteredNovels(_storeState).length >= targetCount) {
        return;
      }
      setState(() {
        _runningAutoFetchEpoch = epoch;
      });
      try {
        var pagesFetched = 0;
        while (pagesFetched < _maxAutoFetchPagesPerBurst &&
            mounted &&
            epoch == _autoFetchEpoch &&
            widget.autoFetchWhenFiltered &&
            _store.hasMore &&
            _filteredNovels(_storeState).length < targetCount) {
          pagesFetched++;
          final ok = await _store.next(finishEasyRefresh: false);
          if (!ok) {
            break;
          }
          if (mounted &&
              epoch == _autoFetchEpoch &&
              widget.autoFetchWhenFiltered &&
              _store.hasMore &&
              _filteredNovels(_storeState).length < targetCount) {
            await Future.delayed(_autoFetchStepDelay);
          }
        }
      } finally {
        if (mounted && _runningAutoFetchEpoch == epoch) {
          setState(() {
            _runningAutoFetchEpoch = null;
          });
        }
      }
    }();
  }

  Future<void> _handleRefresh() async {
    _autoFetchEpoch++;
    final ok = await _store.fetch();
    if (ok && mounted) {
      _ensureFilteredItems(targetCount: _minFilteredItemsToFill);
    }
  }

  Future<void> _handleLoadMore() async {
    if (!widget.autoFetchWhenFiltered || widget.filter == null) {
      await _store.next();
      return;
    }
    final beforeCount = _filteredNovels(_storeState).length;
    final targetCount = beforeCount + _loadMoreTargetDelta;
    final epoch = ++_autoFetchEpoch;
    final previousTask = _autoFetchTask;
    final task = () async {
      if (previousTask != null) {
        await previousTask;
      }
      if (!mounted) return;
      if (epoch != _autoFetchEpoch) {
        _easyRefreshController.finishLoad(IndicatorResult.success);
        return;
      }
      if (!_store.hasMore) {
        _easyRefreshController.finishLoad(IndicatorResult.noMore);
        return;
      }
      setState(() {
        _runningAutoFetchEpoch = epoch;
      });
      var ok = true;
      try {
        var pagesFetched = 0;
        while (pagesFetched < _maxAutoFetchPagesPerBurst &&
            mounted &&
            epoch == _autoFetchEpoch &&
            widget.autoFetchWhenFiltered &&
            _store.hasMore &&
            _filteredNovels(_storeState).length < targetCount) {
          pagesFetched++;
          ok = await _store.next(finishEasyRefresh: false);
          if (!ok) {
            break;
          }
          if (mounted &&
              epoch == _autoFetchEpoch &&
              widget.autoFetchWhenFiltered &&
              _store.hasMore &&
              _filteredNovels(_storeState).length < targetCount) {
            await Future.delayed(_autoFetchStepDelay);
          }
        }
      } finally {
        if (mounted && _runningAutoFetchEpoch == epoch) {
          setState(() {
            _runningAutoFetchEpoch = null;
          });
        }
      }
      if (!mounted) return;
      if (!ok) {
        _easyRefreshController.finishLoad(IndicatorResult.fail);
      } else if (!_store.hasMore) {
        _easyRefreshController.finishLoad(IndicatorResult.noMore);
      } else {
        _easyRefreshController.finishLoad(IndicatorResult.success);
      }
    }();
    _autoFetchTask = task;
    await task;
  }

  Widget _buildFilteredEmptyContent(
    BuildContext context,
    NovelLightingState state,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 64.0, horizontal: 24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: _isAutoFetching
              ? [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16.0),
                  Text(
                    I18n.of(
                      context,
                    ).filtered_loading_more('${state.novels.length}'),
                    textAlign: TextAlign.center,
                  ),
                ]
              : [
                  Text(
                    I18n.of(
                      context,
                    ).filtered_no_matching_results('${state.novels.length}'),
                    textAlign: TextAlign.center,
                  ),
                  if (_store.hasMore) ...[
                    const SizedBox(height: 16.0),
                    OutlinedButton(
                      onPressed: () => _ensureFilteredItems(
                        targetCount: _minFilteredItemsToFill,
                      ),
                      child: Text(I18n.of(context).load_more),
                    ),
                  ],
                ],
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    NovelLightingState state,
    List<Novel> novels,
  ) {
    if (state.errorMessage != null) {
      return Container(
        child: Column(
          mainAxisSize: MainAxisSize.max,
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Text(
                ':(',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
            TextButton(
              onPressed: _handleRefresh,
              child: Text(I18n.of(context).retry),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text('${state.errorMessage}'),
            ),
          ],
        ),
      );
    }
    return _buildListBody(context, state, novels);
  }

  ListView _buildListBody(
    BuildContext context,
    NovelLightingState state,
    List<Novel> novels,
  ) {
    if (novels.isEmpty &&
        state.novels.isNotEmpty &&
        widget.autoFetchWhenFiltered) {
      return ListView(
        padding: EdgeInsets.zero,
        children: [_buildFilteredEmptyContent(context, state)],
      );
    }
    return ListView.builder(
      padding: EdgeInsets.all(0),
      itemBuilder: (context, index) {
        Novel novel = novels[index];
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4.0),
          child: InkWell(
            onTap: () {
              Navigator.of(context, rootNavigator: true).push(
                MaterialPageRoute(
                  builder: (BuildContext context) =>
                      NovelViewerPage(id: novel.id, novel: novel),
                ),
              );
            },
            child: Card(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    flex: 5,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8.0),
                          child: PixivImage(novel.imageUrls.medium, width: 80),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(
                                  top: 8.0,
                                  left: 8.0,
                                ),
                                child: Text(
                                  novel.title,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodyLarge,
                                  maxLines: 3,
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8.0,
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () {
                                        Navigator.of(
                                          context,
                                          rootNavigator: true,
                                        ).push(
                                          MaterialPageRoute(
                                            builder: (_) => NovelUsersPage(
                                              id: novel.user.id,
                                            ),
                                          ),
                                        );
                                      },
                                      child: Text(
                                        novel.user.name,
                                        maxLines: 1,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall!
                                            .copyWith(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .secondary,
                                            ),
                                      ),
                                    ),
                                    Padding(
                                      padding: EdgeInsets.only(left: 8),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.article,
                                            size: 12,
                                            color: Theme.of(context)
                                                .textTheme
                                                .labelSmall!
                                                .color,
                                          ),
                                          SizedBox(width: 2),
                                          Text(
                                            '${novel.textLength}',
                                            style: Theme.of(context)
                                                .textTheme
                                                .labelSmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8.0,
                                ),
                                child: Wrap(
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 2,
                                  runSpacing: 0,
                                  children: [
                                    for (var f in novel.tags)
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 1,
                                        ),
                                        child: Text(
                                          f.name,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              Container(height: 8.0),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 1,
                    child: Column(
                      mainAxisSize: MainAxisSize.max,
                      children: [
                        NovelBookmarkButton(novel: novel),
                        Text(
                          '${novel.totalBookmarks}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
      itemCount: novels.length,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(novelLightingStoreProvider(_tag));
    ref.watch(muteStoreProvider);
    final novels = _filteredNovels(state);
    return Stack(
      children: [
        EasyRefresh(
          onLoad: _handleLoadMore,
          onRefresh: _handleRefresh,
          refreshOnStart: _isNested ? false : true,
          controller: _easyRefreshController,
          header: PixezDefault.header(context),
          child: _buildBody(context, state, novels),
        ),
        if (_isAutoFetching && novels.isNotEmpty)
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: LinearProgressIndicator(minHeight: 2),
          ),
      ],
    );
  }
}
