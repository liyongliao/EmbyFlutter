// ============================================================
// Detail Screen (Movie / TV Show)
// ============================================================
import 'package:cached_network_image/cached_network_image.dart';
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
import 'package:emby_theater/data/models/media_item.dart';

class DetailScreen extends ConsumerWidget {
  const DetailScreen({super.key, required this.itemId});
  final String itemId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final itemAsync = ref.watch(itemDetailProvider(itemId));
    final server = ref.watch(activeServerProvider);

    return itemAsync.when(
      data: (item) => _DetailContent(item: item, server: server),
      loading: () => const Scaffold(body: LoadingWidget()),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorWidget2(message: '加载失败: $e'),
      ),
    );
  }
}

class _DetailContent extends ConsumerWidget {
  const _DetailContent({required this.item, required this.server});
  final MediaItem item;
  final dynamic server;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final backdropUrl = server != null
        ? ApiPaths.backdropImage(server.baseUrl, item.id, maxWidth: 1280)
        : null;
    final posterUrl = server != null
        ? ApiPaths.primaryImage(server.baseUrl, item.id, maxWidth: 400)
        : null;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Hero Backdrop
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            backgroundColor: AppColors.background,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  if (backdropUrl != null)
                    CachedNetworkImage(
                      imageUrl: backdropUrl,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) =>
                          Container(color: AppColors.surfaceVariant),
                    )
                  else
                    Container(color: AppColors.surfaceVariant),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: AppColors.heroGradient,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Content
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title + Poster Row
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Poster
                      ClipRRect(
                        borderRadius: AppRadius.card,
                        child: SizedBox(
                          width: 110,
                          height: 165,
                          child: posterUrl != null
                              ? CachedNetworkImage(
                                  imageUrl: posterUrl,
                                  fit: BoxFit.cover,
                                )
                              : Container(color: AppColors.surfaceVariant),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            // Meta info row
                            Wrap(
                              spacing: AppSpacing.sm,
                              children: [
                                if (item.year != null)
                                  _MetaChip(item.year.toString()),
                                if (item.communityRating != null)
                                  _MetaChip(
                                    '⭐ ${item.communityRating!.toStringAsFixed(1)}',
                                    color: Colors.amber,
                                  ),
                                if (item.formattedDuration.isNotEmpty)
                                  _MetaChip(item.formattedDuration),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            // Genres
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: item.genres
                                  .take(4)
                                  .map((g) => _GenreChip(g))
                                  .toList(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // Play Button
                  _PlayButton(item: item),

                  // Overview
                  if (item.overview != null && item.overview!.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.lg),
                    const Text(
                      '剧情简介',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _ExpandableText(item.overview!),
                  ],

                  // TV Show: Seasons & Episodes
                  if (item.isSeries) ...[
                    const SizedBox(height: AppSpacing.xl),
                    _SeasonsSection(seriesId: item.id),
                  ],

                  // Cast
                  if (item.people.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xl),
                    const Text(
                      '演员阵容',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _CastRow(people: item.people, serverBaseUrl: server?.baseUrl ?? ''),
                  ],

                  const SizedBox(height: AppSpacing.xl),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlayButton extends ConsumerWidget {
  const _PlayButton({required this.item});
  final MediaItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resumePos = item.userData?.playbackPositionTicks;
    final hasResume = resumePos != null && resumePos > 0;

    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () => _play(context, resumePos: hasResume ? resumePos : null),
            icon: const Icon(Icons.play_arrow_rounded, size: 24),
            label: Text(hasResume ? '继续播放' : '立即播放'),
          ),
        ),
        if (hasResume) ...[
          const SizedBox(width: AppSpacing.sm),
          OutlinedButton(
            onPressed: () => _play(context, resumePos: 0),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.textSecondary,
              side: const BorderSide(color: AppColors.surfaceVariant),
              minimumSize: const Size(52, 52),
            ),
            child: const Icon(Icons.replay),
          ),
        ],
      ],
    );
  }

  void _play(BuildContext context, {int? resumePos}) {
    context.push(
      AppRoutes.player,
      extra: {
        'itemId': item.id,
        'title': item.name,
        'mediaSourceId': item.mediaSources?.isNotEmpty == true
            ? item.mediaSources!.first.id
            : null,
        'startPositionTicks': resumePos,
      },
    );
  }
}

class _SeasonsSection extends ConsumerStatefulWidget {
  const _SeasonsSection({required this.seriesId});
  final String seriesId;

  @override
  ConsumerState<_SeasonsSection> createState() => _SeasonsSectionState();
}

class _SeasonsSectionState extends ConsumerState<_SeasonsSection> {
  int _selectedSeasonIndex = 0;

  @override
  Widget build(BuildContext context) {
    final seasonsAsync = ref.watch(seasonsProvider(widget.seriesId));
    return seasonsAsync.when(
      data: (seasons) {
        if (seasons.isEmpty) return const SizedBox.shrink();
        final selectedSeason = seasons[_selectedSeasonIndex];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '剧集列表',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            // Season selector
            SizedBox(
              height: 36,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: seasons.length,
                itemBuilder: (ctx, i) => Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: ChoiceChip(
                    label: Text(seasons[i].name),
                    selected: i == _selectedSeasonIndex,
                    selectedColor: AppColors.primary,
                    backgroundColor: AppColors.surfaceVariant,
                    labelStyle: TextStyle(
                      color: i == _selectedSeasonIndex
                          ? Colors.white
                          : AppColors.textSecondary,
                    ),
                    onSelected: (_) =>
                        setState(() => _selectedSeasonIndex = i),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _EpisodesList(
              seriesId: widget.seriesId,
              seasonId: selectedSeason.id,
            ),
          ],
        );
      },
      loading: () => const LoadingWidget(),
      error: (e, _) => Text('加载季列表失败: $e'),
    );
  }
}

class _EpisodesList extends ConsumerWidget {
  const _EpisodesList({
    required this.seriesId,
    required this.seasonId,
  });
  final String seriesId;
  final String seasonId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final episodesAsync = ref.watch(
        episodesProvider(EpisodesParams(seriesId: seriesId, seasonId: seasonId)));
    final server = ref.watch(activeServerProvider);

    return episodesAsync.when(
      data: (episodes) => Column(
        children: episodes
            .map((ep) => _EpisodeItem(episode: ep, serverBaseUrl: server?.baseUrl ?? ''))
            .toList(),
      ),
      loading: () => const LoadingWidget(),
      error: (e, _) => Text('加载失败: $e'),
    );
  }
}

class _EpisodeItem extends StatelessWidget {
  const _EpisodeItem({required this.episode, required this.serverBaseUrl});
  final MediaItem episode;
  final String serverBaseUrl;

  @override
  Widget build(BuildContext context) {
    final thumbUrl = serverBaseUrl.isNotEmpty
        ? ApiPaths.primaryImage(serverBaseUrl, episode.id, maxWidth: 300)
        : null;
    final progress = episode.userData?.playedPercentage != null
        ? episode.userData!.playedPercentage! / 100
        : null;

    return InkWell(
      onTap: () => context.push(
        AppRoutes.player,
        extra: {
          'itemId': episode.id,
          'title': episode.name,
          'mediaSourceId': null,
          'startPositionTicks': episode.userData?.playbackPositionTicks,
        },
      ),
      borderRadius: AppRadius.card,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            // Thumbnail
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(
                width: 128,
                height: 72,
                child: Stack(
                  children: [
                    thumbUrl != null
                        ? CachedNetworkImage(
                            imageUrl: thumbUrl,
                            fit: BoxFit.cover,
                            width: 128,
                            height: 72,
                          )
                        : Container(
                            color: AppColors.surfaceVariant,
                            child: const Icon(Icons.play_circle_outline,
                                color: AppColors.textHint),
                          ),
                    if (progress != null)
                      Positioned(
                        bottom: 0,
                        left: 0,
                        right: 0,
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 3,
                          color: AppColors.primary,
                          backgroundColor: Colors.transparent,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'E${episode.indexNumber?.toString().padLeft(2, '0') ?? '?'}  ${episode.name}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w500,
                      fontSize: 13,
                    ),
                  ),
                  if (episode.overview != null)
                    Text(
                      episode.overview!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textHint,
                        fontSize: 11,
                      ),
                    ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textHint),
          ],
        ),
      ),
    );
  }
}

// ---- Supporting widgets ----
class _MetaChip extends StatelessWidget {
  const _MetaChip(this.text, {this.color});
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: color ?? AppColors.textSecondary,
        fontSize: 13,
      ),
    );
  }
}

class _GenreChip extends StatelessWidget {
  const _GenreChip(this.genre);
  final String genre;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        genre,
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 11,
        ),
      ),
    );
  }
}

class _CastRow extends StatelessWidget {
  const _CastRow({required this.people, required this.serverBaseUrl});
  final List<PersonInfo> people;
  final String serverBaseUrl;

  @override
  Widget build(BuildContext context) {
    final actors = people.where((p) => p.type == 'Actor').take(12).toList();
    return SizedBox(
      height: 110,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: actors.length,
        itemBuilder: (ctx, i) {
          final person = actors[i];
          final photoUrl = serverBaseUrl.isNotEmpty
              ? ApiPaths.primaryImage(serverBaseUrl, person.id, maxWidth: 160)
              : null;
          return SizedBox(
            width: 72,
            child: Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: AppColors.surfaceVariant,
                    backgroundImage: photoUrl != null
                        ? CachedNetworkImageProvider(photoUrl)
                        : null,
                    child: photoUrl == null
                        ? const Icon(Icons.person, color: AppColors.textHint)
                        : null,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    person.name,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ExpandableText extends StatefulWidget {
  const _ExpandableText(this.text);
  final String text;

  @override
  State<_ExpandableText> createState() => _ExpandableTextState();
}

class _ExpandableTextState extends State<_ExpandableText> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => setState(() => _expanded = !_expanded),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.text,
            maxLines: _expanded ? null : 4,
            overflow: _expanded ? null : TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _expanded ? '收起' : '展开',
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
