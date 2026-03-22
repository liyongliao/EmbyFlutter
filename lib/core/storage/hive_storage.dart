// ============================================================
// Hive Storage Initialization & Box Keys
// ============================================================
import 'package:hive_flutter/hive_flutter.dart';
import 'package:emby_theater/data/models/server_model.dart';
import 'package:emby_theater/data/models/download_task_model.dart';

class HiveBoxes {
  static const String servers = 'servers';
  static const String downloads = 'downloads';
  static const String settings = 'settings';
}

class HiveStorage {
  static Future<void> init() async {
    // Register adapters
    if (!Hive.isAdapterRegistered(ServerModelAdapter().typeId)) {
      Hive.registerAdapter(ServerModelAdapter());
    }
    if (!Hive.isAdapterRegistered(DownloadTaskModelAdapter().typeId)) {
      Hive.registerAdapter(DownloadTaskModelAdapter());
    }

    // Open boxes
    await Hive.openBox<ServerModel>(HiveBoxes.servers);
    await Hive.openBox<DownloadTaskModel>(HiveBoxes.downloads);
    await Hive.openBox(HiveBoxes.settings);
  }

  static Box<ServerModel> get serversBox =>
      Hive.box<ServerModel>(HiveBoxes.servers);

  static Box<DownloadTaskModel> get downloadsBox =>
      Hive.box<DownloadTaskModel>(HiveBoxes.downloads);

  static Box get settingsBox => Hive.box(HiveBoxes.settings);
}
