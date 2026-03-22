// ============================================================
// Download Task Model
// ============================================================
import 'package:hive/hive.dart';

part 'download_task_model.g.dart';

enum DownloadStatus { pending, running, paused, completed, failed }

@HiveType(typeId: 1)
class DownloadTaskModel extends HiveObject {
  @HiveField(0)
  String taskId;

  @HiveField(1)
  String itemId;

  @HiveField(2)
  String title;

  @HiveField(3)
  String? imageUrl;

  @HiveField(4)
  String url;

  @HiveField(5)
  String? localPath;

  @HiveField(6)
  int statusIndex;

  @HiveField(7)
  double progress;

  @HiveField(8)
  DateTime createdAt;

  @HiveField(9)
  int? fileSizeBytes;

  DownloadTaskModel({
    required this.taskId,
    required this.itemId,
    required this.title,
    this.imageUrl,
    required this.url,
    this.localPath,
    this.statusIndex = 0,
    this.progress = 0.0,
    required this.createdAt,
    this.fileSizeBytes,
  });

  DownloadStatus get status => DownloadStatus.values[statusIndex];
  set status(DownloadStatus s) => statusIndex = s.index;
}
