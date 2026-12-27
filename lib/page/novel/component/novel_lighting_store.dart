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

import 'package:dio/dio.dart';
import 'package:easy_refresh/easy_refresh.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:pixez/lighting/lighting_store.dart';
import 'package:pixez/models/novel_recom_response.dart';
import 'package:pixez/network/api_client.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'novel_lighting_store.freezed.dart';
part 'novel_lighting_store.g.dart';

@freezed
abstract class NovelLightingState with _$NovelLightingState {
  const factory NovelLightingState({
    @Default([]) List<Novel> novels,
    String? errorMessage,
  }) = _NovelLightingState;
}

@riverpod
class NovelLightingStore extends _$NovelLightingStore {
  FutureGet? _source;
  EasyRefreshController? controller;
  String? nextUrl;
  int _fetchSeq = 0;
  bool _loadingNext = false;

  bool get hasMore => nextUrl != null && nextUrl!.isNotEmpty;

  @override
  NovelLightingState build(String tag) {
    return const NovelLightingState();
  }

  Future<bool> bind(
    FutureGet source, {
    EasyRefreshController? controller,
  }) async {
    _source = source;
    this.controller = controller;
    return fetch();
  }

  Future<bool> fetch() async {
    final source = _source;
    if (source == null) return false;
    final seq = ++_fetchSeq;
    nextUrl = null;
    state = state.copyWith(errorMessage: null);
    try {
      Response response = await source();
      if (!ref.mounted || seq != _fetchSeq) return false;
      NovelRecomResponse novelRecomResponse = NovelRecomResponse.fromJson(
        response.data,
      );
      nextUrl = novelRecomResponse.nextUrl;
      final novel = novelRecomResponse.novels;
      state = state.copyWith(novels: [...novel], errorMessage: null);
      controller?.finishRefresh(IndicatorResult.success);
      return true;
    } catch (e) {
      if (!ref.mounted || seq != _fetchSeq) return false;
      print(e);
      state = state.copyWith(errorMessage: e.toString());
      controller?.finishRefresh(IndicatorResult.fail);
      return false;
    }
  }

  Future<bool> next({bool finishEasyRefresh = true}) async {
    if (_loadingNext) return false;
    _loadingNext = true;
    final seq = _fetchSeq;
    try {
      if (nextUrl != null && nextUrl!.isNotEmpty) {
        Response response = await apiClient.getNext(nextUrl!);
        if (!ref.mounted || seq != _fetchSeq) return false;
        NovelRecomResponse novelRecomResponse = NovelRecomResponse.fromJson(
          response.data,
        );
        nextUrl = novelRecomResponse.nextUrl;
        final novel = novelRecomResponse.novels;
        state = state.copyWith(novels: [...state.novels, ...novel]);
        if (finishEasyRefresh) {
          controller?.finishLoad(IndicatorResult.success);
        }
      } else {
        if (finishEasyRefresh) {
          controller?.finishLoad(IndicatorResult.noMore);
        }
      }
      return true;
    } catch (e) {
      if (!ref.mounted || seq != _fetchSeq) return false;
      if (finishEasyRefresh) {
        controller?.finishLoad(IndicatorResult.fail);
      }
      return false;
    } finally {
      _loadingNext = false;
    }
  }
}
