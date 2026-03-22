// ============================================================
// Server State Provider
// ============================================================
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:emby_theater/core/storage/hive_storage.dart';
import 'package:emby_theater/data/models/server_model.dart';

final serverListProvider =
    StateNotifierProvider<ServerListNotifier, List<ServerModel>>((ref) {
  return ServerListNotifier();
});

final activeServerProvider = Provider<ServerModel?>((ref) {
  final servers = ref.watch(serverListProvider);
  if (servers.isEmpty) return null;
  return servers.firstWhere(
    (s) => s.isDefault,
    orElse: () => servers.first,
  );
});

class ServerListNotifier extends StateNotifier<List<ServerModel>> {
  ServerListNotifier() : super([]) {
    _loadFromHive();
  }

  void _loadFromHive() {
    final box = HiveStorage.serversBox;
    state = box.values.toList();
  }

  Future<void> addServer(ServerModel server) async {
    final box = HiveStorage.serversBox;
    await box.put(server.id, server);
    state = box.values.toList();
  }

  Future<void> removeServer(String id) async {
    final box = HiveStorage.serversBox;
    await box.delete(id);
    state = box.values.toList();
  }

  Future<void> setDefault(String id) async {
    final box = HiveStorage.serversBox;
    for (final server in box.values) {
      server.isDefault = server.id == id;
      await server.save();
    }
    state = box.values.toList();
  }

  Future<ServerModel> createServer({
    required String name,
    required String baseUrl,
    String? userId,
    String? username,
  }) async {
    final server = ServerModel(
      id: const Uuid().v4(),
      name: name,
      baseUrl: baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl,
      userId: userId,
      username: username,
      isDefault: state.isEmpty,
      addedAt: DateTime.now(),
    );
    await addServer(server);
    return server;
  }

  Future<void> updateServerCredentials({
    required String serverId,
    required String userId,
    required String username,
  }) async {
    final box = HiveStorage.serversBox;
    final server = box.get(serverId);
    if (server != null) {
      server.userId = userId;
      server.username = username;
      await server.save();
      state = box.values.toList();
    }
  }
}
