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

import 'dart:math';

import 'package:easy_refresh/easy_refresh.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixez/component/illust_card.dart';
import 'package:pixez/component/pixez_default_header.dart';
import 'package:pixez/constants.dart';
import 'package:pixez/exts.dart';
import 'package:pixez/i18n.dart';
import 'package:pixez/lighting/lighting_store.dart';
import 'package:pixez/models/illust.dart';
import 'package:pixez/store/mute_store.dart';
import 'package:pixez/store/user_setting.dart';
import 'package:waterfall_flow/waterfall_flow.dart';

class WaterFallLoading extends StatefulWidget {
  const WaterFallLoading({Key? key}) : super(key: key);

  @override
  State<WaterFallLoading> createState() => _WaterFallLoadingState();
}

class _WaterFallLoadingState extends State<WaterFallLoading> {
  @override
  Widget build(BuildContext context) {
    return Container(child: Center(child: CircularProgressIndicator()));
  }
}

class LightingList extends ConsumerStatefulWidget {
  final LightSource source;
  final Widget? header;
  final bool? isNested;
  final ScrollController? scrollController;
  final String? portal;
  final bool? ai;
  final bool Function(Illusts)? filter;
  final Object? filterKey;
  final bool autoFetchWhenFiltered;

  const LightingList({
    Key? key,
    required this.source,
    this.header,
    this.isNested,
    this.scrollController,
    this.portal,
    this.ai,
    this.filter,
    this.filterKey,
    this.autoFetchWhenFiltered = false,
  }) : super(key: key);

  @override
  ConsumerState<LightingList> createState() => _LightingListState();
}

class _LightingListState extends ConsumerState<LightingList> {
  static const int _minFilteredItemsToFill = 6;
  static const int _loadMoreTargetDelta = 4;
  static const int _maxAutoFetchPagesPerBurst = 8;
  static const Duration _autoFetchStepDelay = Duration(milliseconds: 150);

  late final String _tag = '${identityHashCode(this)}';
  late bool _isNested;
  late ScrollController _scrollController;
  late bool _ai;
  int _autoFetchEpoch = 0;
  int? _runningAutoFetchEpoch;
  Future<void>? _autoFetchTask;

  bool get _isAutoFetching => _runningAutoFetchEpoch == _autoFetchEpoch;

  LightingStore get _store => ref.read(lightingStoreProvider(_tag).notifier);
  LightingState get _storeState => ref.read(lightingStoreProvider(_tag));

  @override
  void didUpdateWidget(LightingList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source != widget.source) {
      _updateSource();
    } else if (oldWidget.filterKey != widget.filterKey ||
        oldWidget.autoFetchWhenFiltered != widget.autoFetchWhenFiltered) {
      _autoFetchEpoch++;
      if (widget.autoFetchWhenFiltered &&
          widget.filter != null &&
          _storeState.iStores.isNotEmpty &&
          !_storeState.refreshing) {
        Future.microtask(() {
          if (mounted) {
            _ensureFilteredItems(targetCount: _minFilteredItemsToFill);
          }
        });
      }
    }
  }

  _updateSource() async {
    _autoFetchEpoch++;
    final ok = await _store.update(widget.source);
    if (!mounted) return;
    if (!_isNested &&
        _storeState.errorMessage == null &&
        !_storeState.iStores.isEmpty &&
        _scrollController.hasClients) {
      _scrollController.position.jumpTo(0.0);
    }
    if (ok) {
      _ensureFilteredItems(targetCount: _minFilteredItemsToFill);
    }
  }

  @override
  void initState() {
    _ai = widget.ai ?? false;
    _isNested = widget.isNested ?? false;
    _scrollController = widget.scrollController ?? ScrollController();
    _refreshController = EasyRefreshController(
      controlFinishLoad: true,
      controlFinishRefresh: true,
    );
    super.initState();
    _store.easyRefreshController = _refreshController;
    Future.microtask(() async {
      final ok = await _store.bind(widget.source, portal: widget.portal);
      if (ok && mounted) {
        _ensureFilteredItems(targetCount: _minFilteredItemsToFill);
      }
    });
  }

  @override
  void dispose() {
    _autoFetchEpoch++;
    if (widget.scrollController == null) {
      _scrollController.dispose();
    }
    _refreshController.dispose();
    super.dispose();
  }

  void _ensureFilteredItems({required int targetCount}) {
    if (!widget.autoFetchWhenFiltered ||
        widget.filter == null ||
        !_store.hasMore ||
        _filteredIllusts(_storeState).length >= targetCount) {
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
      if (_filteredIllusts(_storeState).length >= targetCount) {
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
            _filteredIllusts(_storeState).length < targetCount) {
          pagesFetched++;
          final ok = await _store.fetchNext(finishEasyRefresh: false);
          if (!ok) {
            break;
          }
          if (mounted &&
              epoch == _autoFetchEpoch &&
              widget.autoFetchWhenFiltered &&
              _store.hasMore &&
              _filteredIllusts(_storeState).length < targetCount) {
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
    final ok = await _store.fetch(force: true);
    if (ok && mounted) {
      _ensureFilteredItems(targetCount: _minFilteredItemsToFill);
    }
  }

  Future<void> _handleLoadMore() async {
    if (!widget.autoFetchWhenFiltered || widget.filter == null) {
      await _store.fetchNext();
      return;
    }
    final beforeCount = _filteredIllusts(_storeState).length;
    final targetCount = beforeCount + _loadMoreTargetDelta;
    final epoch = ++_autoFetchEpoch;
    final previousTask = _autoFetchTask;
    final task = () async {
      if (previousTask != null) {
        await previousTask;
      }
      if (!mounted) return;
      if (epoch != _autoFetchEpoch) {
        _refreshController.finishLoad(IndicatorResult.success);
        return;
      }
      if (!_store.hasMore) {
        _refreshController.finishLoad(IndicatorResult.noMore);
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
            _filteredIllusts(_storeState).length < targetCount) {
          pagesFetched++;
          ok = await _store.fetchNext(finishEasyRefresh: false);
          if (!ok) {
            break;
          }
          if (mounted &&
              epoch == _autoFetchEpoch &&
              widget.autoFetchWhenFiltered &&
              _store.hasMore &&
              _filteredIllusts(_storeState).length < targetCount) {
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
        _refreshController.finishLoad(IndicatorResult.fail);
      } else if (!_store.hasMore) {
        _refreshController.finishLoad(IndicatorResult.noMore);
      } else {
        _refreshController.finishLoad(IndicatorResult.success);
      }
    }();
    _autoFetchTask = task;
    await task;
  }

  bool backToTopVisible = false;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(lightingStoreProvider(_tag));
    // Mute-filtering with hateByUser reads mute/userSetting state: watch it
    // so the list rebuilds when the filters change.
    ref.watch(muteStoreProvider);
    return Container(child: _buildContent(context, state));
  }

  late EasyRefreshController _refreshController;

  Widget _buildWithoutHeader(
    context,
    LightingState state,
    List<Illusts> illusts,
  ) {
    return NotificationListener<ScrollNotification>(
      onNotification: (ScrollNotification notification) {
        if (widget.isNested == true) {
          return true;
        }
        ScrollMetrics metrics = notification.metrics;
        if (backToTopVisible == metrics.atEdge && mounted) {
          setState(() {
            backToTopVisible = !backToTopVisible;
          });
        }
        return true;
      },
      child: Stack(
        children: [
          EasyRefresh.builder(
            controller: _refreshController,
            header: PixezDefault.header(context),
            footer: PixezDefault.footer(context),
            scrollController: _scrollController,
            onRefresh: _handleRefresh,
            onLoad: _handleLoadMore,
            childBuilder: (context, physics) {
              if (illusts.isEmpty && widget.autoFetchWhenFiltered) {
                return ListView(
                  physics: physics,
                  controller: widget.isNested ?? false
                      ? null
                      : _scrollController,
                  children: [_buildFilteredEmptyContent(context, state)],
                );
              }
              return WaterfallFlow.builder(
                physics: physics,
                controller: widget.isNested ?? false ? null : _scrollController,
                padding: EdgeInsets.all(5.0),
                itemCount: illusts.length,
                itemBuilder: (context, index) {
                  return _buildItem(illusts, index);
                },
                gridDelegate: _buildGridDelegate(),
              );
            },
          ),
          if (_isAutoFetching && illusts.isNotEmpty)
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: LinearProgressIndicator(minHeight: 2),
            ),
        ],
      ),
    );
  }

  List<Illusts> _filteredIllusts(LightingState state) {
    return state.iStores.where((element) {
      if (element.hateByUser(ai: _ai)) return false;
      if (widget.filter != null && !widget.filter!(element)) {
        return false;
      }
      return true;
    }).toList();
  }

  Widget _buildFilteredEmptyContent(
    BuildContext context,
    LightingState state,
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
                    ).filtered_loading_more('${state.iStores.length}'),
                    textAlign: TextAlign.center,
                  ),
                ]
              : [
                  Text(
                    I18n.of(
                      context,
                    ).filtered_no_matching_results('${state.iStores.length}'),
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

  Widget _buildContent(context, LightingState state) {
    return state.errorMessage != null
        ? _buildErrorContent(context, state)
        : state.iStores.isNotEmpty
        ? (widget.header != null
              ? _buildWithHeader(context, state)
              : _buildWithoutHeader(context, state, _filteredIllusts(state)))
        : Container(child: state.refreshing ? WaterFallLoading() : Container());
  }

  Widget _buildErrorContent(context, LightingState state) {
    final errorText = _buildErrorText(context, state);
    return Container(
      child: Column(
        mainAxisSize: MainAxisSize.max,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Container(height: 50),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Text(
              ':(',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ),
          TextButton(
            onPressed: () {
              _store.fetch(force: true);
            },
            child: Text(I18n.of(context).retry),
          ),
          Padding(padding: const EdgeInsets.all(16.0), child: Text(errorText)),
        ],
      ),
    );
  }

  String _buildErrorText(BuildContext context, LightingState state) {
    final errorMessage = state.errorMessage;
    final message = errorMessage?.contains("400") == true
        ? '${I18n.of(context).error_400_hint}\n $errorMessage'
        : '$errorMessage';
    return '(${Constants.tagName}) $message';
  }

  Widget _buildWithHeader(BuildContext context, LightingState state) {
    final illusts = _filteredIllusts(state);
    return NotificationListener<ScrollNotification>(
      onNotification: (ScrollNotification notification) {
        ScrollMetrics metrics = notification.metrics;
        if (backToTopVisible == metrics.atEdge && mounted) {
          setState(() {
            backToTopVisible = !backToTopVisible;
          });
        }
        return true;
      },
      child: EasyRefresh.builder(
        controller: _refreshController,
        scrollController: _scrollController,
        header: PixezDefault.header(context),
        footer: PixezDefault.footer(
          context,
          position: IndicatorPosition.locator,
        ),
        onRefresh: _handleRefresh,
        onLoad: _handleLoadMore,
        childBuilder: ((context, physics) {
          return CustomScrollView(
            physics: physics,
            controller: widget.isNested ?? false ? null : _scrollController,
            slivers: [
              SliverToBoxAdapter(child: Container(child: widget.header)),
              SliverWaterfallFlow(
                gridDelegate: _buildGridDelegate(),
                delegate: SliverChildBuilderDelegate((
                  BuildContext context,
                  int index,
                ) {
                  return _buildItem(illusts, index);
                }, childCount: illusts.length),
              ),
              const FooterLocator.sliver(),
            ],
          );
        }),
      ),
    );
  }

  SliverWaterfallFlowDelegate _buildGridDelegate() {
    final userSetting = ref.watch(userSettingProvider);
    var count = 2;
    if (MediaQuery.of(context).orientation == Orientation.portrait
        ? userSetting.crossAdapt
        : userSetting.hCrossAdapt) {
      count = _buildSliderValue();
    } else {
      count = (MediaQuery.of(context).orientation == Orientation.portrait)
          ? userSetting.crossCount
          : userSetting.hCrossCount;
    }
    return SliverWaterfallFlowDelegateWithFixedCrossAxisCount(
      crossAxisCount: count,
    );
  }

  int _buildSliderValue() {
    final userSetting = ref.watch(userSettingProvider);
    final currentValue =
        (MediaQuery.of(context).orientation == Orientation.portrait
                ? userSetting.crossAdapterWidth
                : userSetting.hCrossAdapterWidth)
            .toDouble();
    var nowAdaptWidth = max(currentValue, 50.0);
    nowAdaptWidth = min(nowAdaptWidth, 2160.0);
    final screenWidth = MediaQuery.of(context).size.width;
    final result = max(screenWidth / nowAdaptWidth, 1.0).toInt();
    return result;
  }

  Widget _buildItem(List<Illusts> illusts, int index) {
    return IllustCard(
      illusts: illusts[index],
      lightingStoreTag: _tag,
      illustsList: illusts,
    );
  }
}
