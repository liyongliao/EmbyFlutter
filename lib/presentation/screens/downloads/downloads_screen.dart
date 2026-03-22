// ============================================================
// Downloads Screen
// ============================================================
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:emby_theater/presentation/providers/download_provider.dart';
import 'package:emby_theater/core/constants/app_colors.dart';
import 'package:emby_theater/core/router/app_router.dart';
import 'package:emby_theater/core/utils/responsive_grid.dart';
import 'package:emby_theater/data/models/download_task_model.dart';

class DownloadsScreen extends ConsumerWidget {
  const DownloadsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(downloadListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('离线下载'),
        actions: [
          if (tasks.isNotEmpty)
            TextButton(
              onPressed: () => _showClearDialog(context, ref),
              child: const Text('清空全部',
                  style: TextStyle(color: AppColors.error)),
            ),
        ],
      ),
      body: tasks.isEmpty
          ? const _EmptyDownloads()
          : ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.md),
              itemCount: tasks.length,
              separatorBuilder: (_, __) =>
                  const Divider(color: AppColors.surfaceVariant, height: 1),
              itemBuilder: (ctx, i) =>
                  _DownloadItem(task: tasks[i]),
            ),
    );
  }

  void _showClearDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('清空下载',
            style: TextStyle(color: AppColors.textPrimary)),
        content: const Text('确定要删除所有下载文件吗？',
            style: TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () {
              ref.read(downloadListProvider.notifier).clearAll();
              Navigator.pop(context);
            },
            child: const Text('删除', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }
}

class _DownloadItem extends ConsumerWidget {
  const _DownloadItem({required this.task});
  final DownloadTaskModel task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isCompleted = task.status == DownloadStatus.completed;
    final isFailed = task.status == DownloadStatus.failed;
    final isRunning = task.status == DownloadStatus.running;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
          vertical: AppSpacing.sm, horizontal: 0),
      leading: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          isCompleted ? Icons.check_circle : Icons.movie_outlined,
          color: isCompleted ? AppColors.success : AppColors.textHint,
        ),
      ),
      title: Text(
        task.title,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w500,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),
          if (isRunning) ...[
            LinearProgressIndicator(
              value: task.progress / 100,
              color: AppColors.primary,
              backgroundColor: AppColors.surfaceVariant,
            ),
            const SizedBox(height: 4),
            Text(
              '${task.progress.toStringAsFixed(1)}%',
              style: const TextStyle(
                  color: AppColors.textSecondary, fontSize: 12),
            ),
          ] else if (isCompleted)
            const Text(
              '下载完成',
              style: TextStyle(color: AppColors.success, fontSize: 12),
            )
          else if (isFailed)
            const Text(
              '下载失败',
              style: TextStyle(color: AppColors.error, fontSize: 12),
            )
          else
            Text(
              task.status.name,
              style: const TextStyle(
                  color: AppColors.textHint, fontSize: 12),
            ),
        ],
      ),
      trailing: PopupMenuButton<String>(
        color: AppColors.surface,
        icon: const Icon(Icons.more_vert, color: AppColors.textHint),
        onSelected: (action) {
          switch (action) {
            case 'play':
              if (task.localPath != null) {
                context.push(
                  AppRoutes.player,
                  extra: {
                    'itemId': task.itemId,
                    'title': task.title,
                    'mediaSourceId': null,
                    'startPositionTicks': null,
                  },
                );
              }
              break;
            case 'delete':
              ref.read(downloadListProvider.notifier).deleteTask(task.taskId);
              break;
          }
        },
        itemBuilder: (_) => [
          if (isCompleted)
            const PopupMenuItem(
              value: 'play',
              child: Row(
                children: [
                  Icon(Icons.play_arrow, color: AppColors.primary, size: 18),
                  SizedBox(width: 8),
                  Text('播放', style: TextStyle(color: AppColors.textPrimary)),
                ],
              ),
            ),
          const PopupMenuItem(
            value: 'delete',
            child: Row(
              children: [
                Icon(Icons.delete_outline, color: AppColors.error, size: 18),
                SizedBox(width: 8),
                Text('删除', style: TextStyle(color: AppColors.error)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyDownloads extends StatelessWidget {
  const _EmptyDownloads();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.download_outlined,
              color: AppColors.textHint, size: 64),
          SizedBox(height: AppSpacing.md),
          Text(
            '暂无下载内容',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 16),
          ),
          SizedBox(height: AppSpacing.sm),
          Text(
            '在详情页点击下载按钮即可添加离线内容',
            style: TextStyle(color: AppColors.textHint, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
