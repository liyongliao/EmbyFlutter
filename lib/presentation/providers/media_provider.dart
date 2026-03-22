// ============================================================
// Media Provider (Library, Home, Detail)
// ============================================================
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:emby_theater/data/models/media_item.dart';
import 'package:emby_theater/data/datasources/remote/emby_api_service.dart';
import 'server_provider.dart';
import 'auth_provider.dart';

// Active user ID
final activeUserIdProvider = Provider<String?>((ref) {
  return ref.watch(activeServerProvider)?.userId;
});

// User views (libraries)
final userViewsProvider = FutureProvider<List<MediaItem>>((ref) async {
  final userId = ref.watch(activeUserIdProvider);
  if (userId == null) return [];
  final api = ref.watch(embyApiServiceProvider);
  return api.getUserViews(userId);
});

// Resume items (continue watching)
final resumeItemsProvider = FutureProvider<List<MediaItem>>((ref) async {
  final userId = ref.watch(activeUserIdProvider);
  if (userId == null) return [];
  final api = ref.watch(embyApiServiceProvider);
  return api.getResumeItems(userId);
});

// Latest items for a library
final latestItemsProvider =
    FutureProvider.family<List<MediaItem>, String>((ref, parentId) async {
  final userId = ref.watch(activeUserIdProvider);
  if (userId == null) return [];
  final api = ref.watch(embyApiServiceProvider);
  return api.getLatestItems(userId, parentId);
});

// Library items with pagination
class LibraryParams {
  final String parentId;
  final String? searchTerm;
  final String? includeItemTypes;
  final int startIndex;
  final int limit;

  const LibraryParams({
    required this.parentId,
    this.searchTerm,
    this.includeItemTypes,
    this.startIndex = 0,
    this.limit = 40,
  });
}

final libraryItemsProvider = FutureProvider.family<Map<String, dynamic>, LibraryParams>(
  (ref, params) async {
    final userId = ref.watch(activeUserIdProvider);
    if (userId == null) return {'Items': [], 'TotalRecordCount': 0};
    final api = ref.watch(embyApiServiceProvider);
    return api.getItems(
      userId: userId,
      parentId: params.parentId,
      searchTerm: params.searchTerm,
      includeItemTypes: params.includeItemTypes,
      startIndex: params.startIndex,
      limit: params.limit,
    );
  },
);

// Item detail
final itemDetailProvider =
    FutureProvider.family<MediaItem, String>((ref, itemId) async {
  final userId = ref.watch(activeUserIdProvider);
  if (userId == null) throw Exception('Not authenticated');
  final api = ref.watch(embyApiServiceProvider);
  return api.getItemInfo(userId, itemId);
});

// Seasons
final seasonsProvider =
    FutureProvider.family<List<MediaItem>, String>((ref, seriesId) async {
  final userId = ref.watch(activeUserIdProvider);
  if (userId == null) return [];
  final api = ref.watch(embyApiServiceProvider);
  return api.getSeasons(userId, seriesId);
});

// Episodes
class EpisodesParams {
  final String seriesId;
  final String seasonId;
  const EpisodesParams({required this.seriesId, required this.seasonId});
}

final episodesProvider =
    FutureProvider.family<List<MediaItem>, EpisodesParams>((ref, params) async {
  final userId = ref.watch(activeUserIdProvider);
  if (userId == null) return [];
  final api = ref.watch(embyApiServiceProvider);
  return api.getEpisodes(userId, params.seriesId, params.seasonId);
});

// Search
final searchQueryProvider = StateProvider<String>((ref) => '');

final searchResultsProvider = FutureProvider<List<MediaItem>>((ref) async {
  final query = ref.watch(searchQueryProvider);
  if (query.isEmpty) return [];
  final userId = ref.watch(activeUserIdProvider);
  if (userId == null) return [];
  final api = ref.watch(embyApiServiceProvider);
  final result = await api.getItems(
    userId: userId,
    searchTerm: query,
    limit: 60,
    fields: 'Overview,UserData,SeriesName',
  );
  return (result['Items'] as List<dynamic>)
      .map((e) => MediaItem.fromJson(e as Map<String, dynamic>))
      .toList();
});
