// ============================================================
// Home Screen
// ============================================================
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:emby_theater/presentation/providers/media_provider.dart';
import 'package:emby_theater/presentation/providers/server_provider.dart';
import 'package:emby_theater/presentation/providers/auth_provider.dart';
import 'package:emby_theater/presentation/widgets/media_card.dart';
import 'package:emby_theater/core/constants/app_colors.dart';
import 'package:emby_theater/core/constants/api_paths.dart';
import 'package:emby_theater/core/router/app_router.dart';
import 'package:emby_theater/core/utils/responsive_grid.dart';
import 'package:emby_theater/data/models/media_item.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final server = ref.watch(activeServerProvider);
    final viewsAsync = ref.watch(userViewsProvider);
    final resumeAsync = ref.watch(resumeItemsProvider);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // App Bar
          SliverAppBar(
            floating: true,
            backgroundColor: AppColors.background,
            title: Row(
              children: [
                const Icon(Icons.movie_filter_rounded,
                    color: AppColors.primary, size: 24),
                const SizedBox(width: 8),
                const Text('Emby Theater'),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.account_circle_outlined),
                onPressed: () => _showServerMenu(context, ref),
              ),
            ],
          ),

          // Continue watching
          resumeAsync.when(
            data: (items) {
              if (items.isEmpty) return const SliverToBoxAdapter(child: SizedBox.shrink());
              return SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionHeader(title: '继续观看'),
                    SizedBox(
                      height: 200,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md),
                        itemCount: items.length,
                        itemBuilder: (ctx, i) {
                          final item = items[i];
                          final imageUrl = server != null
                              ? ApiPaths.backdropImage(server.baseUrl, item.id,
                                  maxWidth: 400)
                              : null;
                          final progress = item.userData?.playedPercentage != null
                              ? item.userData!.playedPercentage! / 100
                              : null;
                          return SizedBox(
                            width: 280,
                            child: Padding(
                              padding:
                                  const EdgeInsets.only(right: AppSpacing.sm),
                              child: MediaCard(
                                imageUrl: imageUrl,
                                title: item.isEpisode
                                    ? '${item.seriesName} S${item.parentIndexNumber}E${item.indexNumber}'
                                    : item.name,
                                subtitle: item.isEpisode ? item.name : null,
                                progress: progress,
                                aspectRatio: 16 / 9,
                                onTap: () => context.push(
                                  '${AppRoutes.detail}/${item.id}',
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
            loading: () => const SliverToBoxAdapter(child: SizedBox.shrink()),
            error: (_, __) => const SliverToBoxAdapter(child: SizedBox.shrink()),
          ),

          // Libraries
          viewsAsync.when(
            data: (libraries) {
              if (libraries.isEmpty) {
                return const SliverToBoxAdapter(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(AppSpacing.xl),
                      child: Text(
                        '未找到媒体库，请检查 Emby 服务器配置',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  ),
                );
              }
              return SliverList(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) => _LibrarySection(
                    library: libraries[i],
                    serverBaseUrl: server?.baseUrl ?? '',
                  ),
                  childCount: libraries.length,
                ),
              );
            },
            loading: () => const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: LoadingWidget(),
              ),
            ),
            error: (err, _) => SliverToBoxAdapter(
              child: ErrorWidget2(
                message: '加载媒体库失败: $err',
                onRetry: () => ref.refresh(userViewsProvider),
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xl)),
        ],
      ),
    );
  }

  void _showServerMenu(BuildContext context, WidgetRef ref) {
    final server = ref.read(activeServerProvider);
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => _ServerMenuSheet(server: server),
    );
  }
}

class _LibrarySection extends ConsumerWidget {
  const _LibrarySection({
    required this.library,
    required this.serverBaseUrl,
  });

  final MediaItem library;
  final String serverBaseUrl;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final latestAsync = ref.watch(latestItemsProvider(library.id));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: library.name,
          onSeeAll: () => context.push(
            '${AppRoutes.library}/${library.id}?name=${Uri.encodeComponent(library.name)}',
          ),
        ),
        latestAsync.when(
          data: (items) {
            if (items.isEmpty) return const SizedBox.shrink();
            final cols = ResponsiveGrid.sectionColumns(context);
            return SizedBox(
              height: 210,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                itemCount: items.length,
                itemBuilder: (ctx, i) {
                  final item = items[i];
                  final imageUrl = serverBaseUrl.isNotEmpty
                      ? ApiPaths.primaryImage(serverBaseUrl, item.id,
                          maxWidth: 300)
                      : null;
                  return SizedBox(
                    width: 120,
                    child: Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.sm),
                      child: MediaCard(
                        imageUrl: imageUrl,
                        title: item.name,
                        subtitle: item.year?.toString(),
                        rating: item.communityRating,
                        heroTag: 'item_${item.id}',
                        onTap: () =>
                            context.push('${AppRoutes.detail}/${item.id}'),
                      ),
                    ),
                  );
                },
              ),
            );
          },
          loading: () => const SizedBox(
            height: 210,
            child: LoadingWidget(),
          ),
          error: (_, __) => const SizedBox.shrink(),
        ),
      ],
    );
  }
}

class _ServerMenuSheet extends ConsumerWidget {
  const _ServerMenuSheet({this.server});
  final dynamic server;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final servers = ref.watch(serverListProvider);
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '服务器管理',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ...servers.map((s) => ListTile(
                leading: Icon(
                  Icons.dns,
                  color: s.isDefault ? AppColors.primary : AppColors.textHint,
                ),
                title: Text(s.name,
                    style: const TextStyle(color: AppColors.textPrimary)),
                subtitle: Text(s.baseUrl,
                    style: const TextStyle(
                        color: AppColors.textHint, fontSize: 12)),
                trailing: s.isDefault
                    ? const Icon(Icons.check_circle,
                        color: AppColors.primary, size: 18)
                    : null,
                onTap: () {
                  ref.read(serverListProvider.notifier).setDefault(s.id);
                  Navigator.pop(context);
                },
              )),
          const Divider(color: AppColors.surfaceVariant),
          ListTile(
            leading:
                const Icon(Icons.add_circle_outline, color: AppColors.primary),
            title: const Text('添加服务器',
                style: TextStyle(color: AppColors.primary)),
            onTap: () {
              Navigator.pop(context);
              context.go(AppRoutes.serverSetup);
            },
          ),
          ListTile(
            leading: const Icon(Icons.logout, color: AppColors.error),
            title: const Text('退出登录',
                style: TextStyle(color: AppColors.error)),
            onTap: () async {
              if (server != null) {
                await ref.read(authNotifierProvider.notifier).logout(server.id);
              }
              if (context.mounted) Navigator.pop(context);
            },
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }
}
