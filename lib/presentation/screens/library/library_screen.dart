// ============================================================
// Library Screen (Grid Browse)
// ============================================================
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:emby_theater/data/datasources/remote/emby_api_service.dart';
import 'package:emby_theater/presentation/providers/media_provider.dart';
import 'package:emby_theater/presentation/providers/server_provider.dart';
import 'package:emby_theater/presentation/widgets/media_card.dart';
import 'package:emby_theater/core/constants/app_colors.dart';
import 'package:emby_theater/core/constants/api_paths.dart';
import 'package:emby_theater/core/router/app_router.dart';
import 'package:emby_theater/core/utils/responsive_grid.dart';
import 'package:emby_theater/data/models/media_item.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({
    super.key,
    required this.libraryId,
    required this.libraryName,
  });

  final String libraryId;
  final String libraryName;

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  final List<MediaItem> _items = [];
  int _startIndex = 0;
  int _totalCount = 0;
  bool _isLoading = false;
  bool _hasMore = true;
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadItems();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 300 &&
        !_isLoading &&
        _hasMore) {
      _loadItems();
    }
  }

  Future<void> _loadItems({bool refresh = false}) async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    if (refresh) {
      _items.clear();
      _startIndex = 0;
      _hasMore = true;
    }

    try {
      final userId = ref.read(activeUserIdProvider);
      final api = ref.read(embyApiServiceProvider);
      if (userId == null) return;

      final result = await api.getItems(
        userId: userId,
        parentId: widget.libraryId,
        startIndex: _startIndex,
        limit: 40,
        sortBy: 'SortName',
      );

      final newItems = (result['Items'] as List<dynamic>)
          .map((e) => MediaItem.fromJson(e as Map<String, dynamic>))
          .toList();

      setState(() {
        _items.addAll(newItems);
        _totalCount = result['TotalRecordCount'] as int? ?? 0;
        _startIndex += newItems.length;
        _hasMore = _startIndex < _totalCount;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final server = ref.watch(activeServerProvider);
    final cols = ResponsiveGrid.columns(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.libraryName),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list_outlined),
            onPressed: () {},
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => _loadItems(refresh: true),
        child: _items.isEmpty && _isLoading
            ? SkeletonGrid(crossAxisCount: cols)
            : GridView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(AppSpacing.md),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cols,
                  crossAxisSpacing: AppSpacing.sm,
                  mainAxisSpacing: AppSpacing.sm,
                  childAspectRatio: 0.55,
                ),
                itemCount: _items.length + (_hasMore ? cols : 0),
                itemBuilder: (ctx, i) {
                  if (i >= _items.length) {
                    return const _ShimmerCard();
                  }
                  final item = _items[i];
                  final imageUrl = server != null
                      ? ApiPaths.primaryImage(server.baseUrl, item.id,
                          maxWidth: 300)
                      : null;
                  return MediaCard(
                    imageUrl: imageUrl,
                    title: item.name,
                    subtitle: item.year?.toString(),
                    rating: item.communityRating,
                    heroTag: 'lib_${item.id}',
                    onTap: () =>
                        context.push('${AppRoutes.detail}/${item.id}'),
                  );
                },
              ),
      ),
    );
  }
}

class _ShimmerCard extends StatelessWidget {
  const _ShimmerCard();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: AppRadius.card,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Container(height: 12, color: AppColors.surfaceVariant),
      ],
    );
  }
}
