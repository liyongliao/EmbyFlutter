// ============================================================
// Data Models
// ============================================================
import 'package:hive/hive.dart';

part 'server_model.g.dart';

@HiveType(typeId: 0)
class ServerModel extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String name;

  @HiveField(2)
  String baseUrl;

  @HiveField(3)
  String? userId;

  @HiveField(4)
  String? username;

  @HiveField(5)
  bool isDefault;

  @HiveField(6)
  DateTime addedAt;

  ServerModel({
    required this.id,
    required this.name,
    required this.baseUrl,
    this.userId,
    this.username,
    this.isDefault = false,
    required this.addedAt,
  });

  ServerModel copyWith({
    String? id,
    String? name,
    String? baseUrl,
    String? userId,
    String? username,
    bool? isDefault,
    DateTime? addedAt,
  }) {
    return ServerModel(
      id: id ?? this.id,
      name: name ?? this.name,
      baseUrl: baseUrl ?? this.baseUrl,
      userId: userId ?? this.userId,
      username: username ?? this.username,
      isDefault: isDefault ?? this.isDefault,
      addedAt: addedAt ?? this.addedAt,
    );
  }

  @override
  String toString() => 'ServerModel(id: $id, name: $name, baseUrl: $baseUrl)';
}
