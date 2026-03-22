// ============================================================
// Download Provider
// ============================================================
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import 'package:dio/dio.dart';
import 'dart:io';
import 'package:emby_theater/core/storage/hive_storage.dart';
import 'package:emby_theater/data/models/download_task_model.dart';

final downloadListProvider =
    StateNotifierProvider<DownloadNotifier, List<DownloadTaskModel>>((ref) {
  return DownloadNotifier();
});

class DownloadNotifier extends StateNotifier<List<DownloadTaskModel>> {
  DownloadNotifier() : super([]) {
    _loadFromHive();
  }

  final _dio = Dio();

  void _loadFromHive() {
    final box = HiveStorage.downloadsBox;
    state = box.values.toList();
  }

  Future<void> startDownload({
    required String itemId,
    required String title,
    required String url,
    String? imageUrl,
  }) async {
    // Check if already downloading
    if (state.any((t) => t.itemId == itemId)) return;

    final taskId = const Uuid().v4();
    final dir = await getApplicationDocumentsDirectory();
    final fileName = '${itemId}_download';
    final savePath = '${dir.path}/emby_downloads/$fileName';

    // Create download dir
    await Directory('${dir.path}/emby_downloads').create(recursive: true);

    final task = DownloadTaskModel(
      taskId: taskId,
      itemId: itemId,
      title: title,
      imageUrl: imageUrl,
      url: url,
      localPath: savePath,
      statusIndex: DownloadStatus.pending.index,
      progress: 0.0,
      createdAt: DateTime.now(),
    );

    final box = HiveStorage.downloadsBox;
    await box.put(taskId, task);
    state = [...state, task];

    _performDownload(task);
  }

  Future<void> _performDownload(DownloadTaskModel task) async {
    _updateTask(task.taskId, status: DownloadStatus.running);

    try {
      await _dio.download(
        task.url,
        task.localPath!,
        onReceiveProgress: (received, total) {
          if (total > 0) {
            final progress = received / total * 100;
            _updateTask(task.taskId, progress: progress);
          }
        },
      );
      _updateTask(task.taskId,
          status: DownloadStatus.completed, progress: 100.0);
    } catch (e) {
      _updateTask(task.taskId, status: DownloadStatus.failed);
    }
  }

  void _updateTask(String taskId,
      {DownloadStatus? status, double? progress}) {
    final box = HiveStorage.downloadsBox;
    final task = box.get(taskId);
    if (task == null) return;
    if (status != null) task.statusIndex = status.index;
    if (progress != null) task.progress = progress;
    task.save();
    state = box.values.toList();
  }

  Future<void> deleteTask(String taskId) async {
    final box = HiveStorage.downloadsBox;
    final task = box.get(taskId);
    if (task?.localPath != null) {
      final file = File(task!.localPath!);
      if (await file.exists()) await file.delete();
    }
    await box.delete(taskId);
    state = box.values.toList();
  }

  Future<void> clearAll() async {
    for (final task in state) {
      if (task.localPath != null) {
        final file = File(task.localPath!);
        if (await file.exists()) await file.delete();
      }
    }
    await HiveStorage.downloadsBox.clear();
    state = [];
  }
}
