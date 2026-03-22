// ============================================================
// Emby API Client (Dio)
// ============================================================
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:emby_theater/core/constants/api_paths.dart';
import 'package:emby_theater/data/models/media_item.dart';
import 'package:emby_theater/presentation/providers/auth_provider.dart';
import 'package:emby_theater/presentation/providers/server_provider.dart';

// ---- Dio Provider ----
final dioProvider = Provider<Dio>((ref) {
  final dio = Dio();

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        final server = ref.read(activeServerProvider);
        final token = ref.read(accessTokenProvider);

        if (server != null) {
          options.baseUrl = server.baseUrl;
        }

        // Emby Authorization header
        final authHeader = [
          'MediaBrowser Client="Emby Theater"',
          'Device="Flutter"',
          'DeviceId="emby_theater_flutter_001"',
          'Version="1.0.0"',
          if (token != null) 'Token="$token"',
        ].join(', ');

        options.headers['X-Emby-Authorization'] = authHeader;
        options.headers['Content-Type'] = 'application/json';
        return handler.next(options);
      },
      onError: (error, handler) {
        return handler.next(error);
      },
    ),
  );

  return dio;
});

// ---- Emby API Service ----
class EmbyApiService {
  EmbyApiService(this._dio);
  final Dio _dio;

  // Auth
  Future<Map<String, dynamic>> authenticateByName({
    required String baseUrl,
    required String username,
    required String password,
  }) async {
    final response = await _dio.post(
      ApiPaths.authenticateByName,
      options: Options(extra: {'baseUrl': baseUrl}),
      data: {'Username': username, 'Pw': password},
    );
    return response.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getPublicInfo(String baseUrl) async {
    final response = await _dio.get(
      ApiPaths.publicInfo,
      options: Options(extra: {'baseUrl': baseUrl}),
    );
    return response.data as Map<String, dynamic>;
  }

  // Libraries
  Future<List<MediaItem>> getUserViews(String userId) async {
    final response = await _dio.get(ApiPaths.userViews(userId));
    final items = (response.data['Items'] as List<dynamic>)
        .map((e) => MediaItem.fromJson(e as Map<String, dynamic>))
        .toList();
    return items;
  }

  // Browse items
  Future<Map<String, dynamic>> getItems({
    required String userId,
    String? parentId,
    String? searchTerm,
    String? includeItemTypes,
    String? sortBy,
    String? sortOrder,
    int startIndex = 0,
    int limit = 40,
    String fields = 'Overview,Genres,People,Studios,MediaSources,UserData',
  }) async {
    final queryParams = <String, dynamic>{
      'Fields': fields,
      'StartIndex': startIndex,
      'Limit': limit,
      'SortBy': sortBy ?? 'SortName',
      'SortOrder': sortOrder ?? 'Ascending',
      if (parentId != null) 'ParentId': parentId,
      if (searchTerm != null && searchTerm.isNotEmpty) 'SearchTerm': searchTerm,
      if (includeItemTypes != null) 'IncludeItemTypes': includeItemTypes,
      'Recursive': true,
    };
    final response = await _dio.get(
      ApiPaths.userItems(userId),
      queryParameters: queryParams,
    );
    return response.data as Map<String, dynamic>;
  }

  Future<List<MediaItem>> getResumeItems(String userId) async {
    final response = await _dio.get(
      ApiPaths.resumeItems(userId),
      queryParameters: {
        'Limit': 10,
        'Fields': 'Overview,UserData,SeriesName',
      },
    );
    return (response.data['Items'] as List<dynamic>)
        .map((e) => MediaItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<MediaItem>> getLatestItems(
      String userId, String parentId) async {
    final response = await _dio.get(
      ApiPaths.latestItems(userId, parentId),
      queryParameters: {
        'Limit': 16,
        'Fields': 'Overview,UserData',
      },
    );
    return (response.data as List<dynamic>)
        .map((e) => MediaItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<MediaItem> getItemInfo(String userId, String itemId) async {
    final response =
        await _dio.get(ApiPaths.itemInfo(userId, itemId));
    return MediaItem.fromJson(response.data as Map<String, dynamic>);
  }

  Future<List<MediaItem>> getSeasons(
      String userId, String seriesId) async {
    final response = await _dio.get(ApiPaths.seasons(userId, seriesId));
    return (response.data['Items'] as List<dynamic>)
        .map((e) => MediaItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<MediaItem>> getEpisodes(
      String userId, String seriesId, String seasonId) async {
    final response =
        await _dio.get(ApiPaths.episodes(userId, seriesId, seasonId));
    return (response.data['Items'] as List<dynamic>)
        .map((e) => MediaItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // Playback
  Future<Map<String, dynamic>> getPlaybackInfo({
    required String itemId,
    required String userId,
  }) async {
    final response = await _dio.post(
      ApiPaths.playbackInfo(itemId),
      queryParameters: {'UserId': userId},
      data: {
        'UserId': userId,
        'AutoOpenLiveStream': true,
        'IsPlayback': true,
        'MaxStreamingBitrate': 140000000,
      },
    );
    return response.data as Map<String, dynamic>;
  }

  Future<void> reportPlaybackStart({
    required String itemId,
    required String mediaSourceId,
    required String playSessionId,
  }) async {
    await _dio.post(
      ApiPaths.sessionPlaying,
      data: {
        'ItemId': itemId,
        'MediaSourceId': mediaSourceId,
        'PlaySessionId': playSessionId,
        'CanSeek': true,
        'IsPaused': false,
        'IsMuted': false,
        'PositionTicks': 0,
      },
    );
  }

  Future<void> reportPlaybackProgress({
    required String itemId,
    required String mediaSourceId,
    required String playSessionId,
    required int positionTicks,
    required bool isPaused,
  }) async {
    await _dio.post(
      ApiPaths.sessionProgress,
      data: {
        'ItemId': itemId,
        'MediaSourceId': mediaSourceId,
        'PlaySessionId': playSessionId,
        'PositionTicks': positionTicks,
        'IsPaused': isPaused,
        'IsMuted': false,
      },
    );
  }

  Future<void> reportPlaybackStopped({
    required String itemId,
    required String mediaSourceId,
    required String playSessionId,
    required int positionTicks,
  }) async {
    await _dio.post(
      ApiPaths.sessionStopped,
      data: {
        'ItemId': itemId,
        'MediaSourceId': mediaSourceId,
        'PlaySessionId': playSessionId,
        'PositionTicks': positionTicks,
      },
    );
  }
}

final embyApiServiceProvider = Provider<EmbyApiService>((ref) {
  final dio = ref.watch(dioProvider);
  return EmbyApiService(dio);
});
