// ============================================================
// Search Screen
// ============================================================
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:emby_theater/presentation/providers/media_provider.dart';
import 'package:emby_theater/presentation/providers/server_provider.dart';
import 'package:emby_theater/presentation/widgets/media_card.dart';
import 'package:emby_theater/core/constants/app_colors.dart';
import 'package:emby_theater/core/constants/api_paths.dart';
import 'package:emby_theater/core/router/app_router.dart';
import 'package:emby_theater/core/utils/responsive_grid.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final server = ref.watch(activeServerProvider);
    final query = ref.watch(searchQueryProvider);
    final resultsAsync = ref.watch(searchResultsProvider);
    final cols = ResponsiveGrid.columns(context);

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          style: const TextStyle(color: AppColors.textPrimary),
          decoration: const InputDecoration(
            hintText: '搜索电影、剧集...',
            hintStyle: TextStyle(color: AppColors.textHint),
            border: InputBorder.none,
            filled: false,
          ),
          autofocus: true,
          onChanged: (v) {
            ref.read(searchQueryProvider.notifier).state = v;
          },
        ),
        actions: [
          if (_controller.text.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear),
              onPressed: () {
                _controller.clear();
                ref.read(searchQueryProvider.notifier).state = '';
              },
            ),
        ],
      ),
      body: query.isEmpty
          ? const _SearchEmptyState()
          : resultsAsync.when(
              data: (items) {
                if (items.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.search_off,
                            color: AppColors.textHint, size: 48),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          '未找到"$query"相关内容',
                          style: const TextStyle(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  );
                }
                return GridView.builder(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: cols,
                    crossAxisSpacing: AppSpacing.sm,
                    mainAxisSpacing: AppSpacing.sm,
                    childAspectRatio: 0.55,
                  ),
                  itemCount: items.length,
                  itemBuilder: (ctx, i) {
                    final item = items[i];
                    final imageUrl = server != null
                        ? ApiPaths.primaryImage(server.baseUrl, item.id,
                            maxWidth: 300)
                        : null;
                    return MediaCard(
                      imageUrl: imageUrl,
                      title: item.name,
                      subtitle: [
                        item.type == 'Movie'
                            ? '电影'
                            : item.type == 'Series'
                                ? '剧集'
                                : item.type,
                        if (item.year != null) item.year.toString(),
                      ].join(' · '),
                      rating: item.communityRating,
                      onTap: () =>
                          context.push('${AppRoutes.detail}/${item.id}'),
                    );
                  },
                );
              },
              loading: () => SkeletonGrid(crossAxisCount: cols),
              error: (e, _) => ErrorWidget2(message: '搜索出错: $e'),
            ),
    );
  }
}

class _SearchEmptyState extends StatelessWidget {
  const _SearchEmptyState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search, color: AppColors.textHint, size: 64),
          SizedBox(height: AppSpacing.md),
          Text(
            '输入关键词搜索电影或剧集',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
