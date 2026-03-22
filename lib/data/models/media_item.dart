// ============================================================
// Emby Media Item Model
// ============================================================

class MediaItem {
  final String id;
  final String name;
  final String type; // Movie, Series, Episode, Season, MusicAlbum
  final String? overview;
  final int? year;
  final double? communityRating;
  final double? criticRating;
  final int? runTimeTicks;
  final List<String> genres;
  final List<String> studios;
  final List<PersonInfo> people;
  final UserData? userData;
  final List<MediaSource>? mediaSources;
  final String? seriesId;
  final String? seriesName;
  final String? seasonId;
  final int? indexNumber; // episode number
  final int? parentIndexNumber; // season number
  final String? imageBlurHash;

  const MediaItem({
    required this.id,
    required this.name,
    required this.type,
    this.overview,
    this.year,
    this.communityRating,
    this.criticRating,
    this.runTimeTicks,
    this.genres = const [],
    this.studios = const [],
    this.people = const [],
    this.userData,
    this.mediaSources,
    this.seriesId,
    this.seriesName,
    this.seasonId,
    this.indexNumber,
    this.parentIndexNumber,
    this.imageBlurHash,
  });

  factory MediaItem.fromJson(Map<String, dynamic> json) {
    return MediaItem(
      id: json['Id'] as String,
      name: json['Name'] as String? ?? '',
      type: json['Type'] as String? ?? 'Unknown',
      overview: json['Overview'] as String?,
      year: json['ProductionYear'] as int?,
      communityRating: (json['CommunityRating'] as num?)?.toDouble(),
      criticRating: (json['CriticRating'] as num?)?.toDouble(),
      runTimeTicks: json['RunTimeTicks'] as int?,
      genres: (json['Genres'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      studios: (json['Studios'] as List<dynamic>?)
              ?.map((e) => (e as Map<String, dynamic>)['Name'] as String)
              .toList() ??
          [],
      people: (json['People'] as List<dynamic>?)
              ?.map((e) => PersonInfo.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      userData: json['UserData'] != null
          ? UserData.fromJson(json['UserData'] as Map<String, dynamic>)
          : null,
      mediaSources: (json['MediaSources'] as List<dynamic>?)
          ?.map((e) => MediaSource.fromJson(e as Map<String, dynamic>))
          .toList(),
      seriesId: json['SeriesId'] as String?,
      seriesName: json['SeriesName'] as String?,
      seasonId: json['SeasonId'] as String?,
      indexNumber: json['IndexNumber'] as int?,
      parentIndexNumber: json['ParentIndexNumber'] as int?,
    );
  }

  /// Duration in seconds
  int? get durationSeconds =>
      runTimeTicks != null ? (runTimeTicks! / 10000000).round() : null;

  String get formattedDuration {
    if (durationSeconds == null) return '';
    final h = durationSeconds! ~/ 3600;
    final m = (durationSeconds! % 3600) ~/ 60;
    if (h > 0) return '${h}h ${m}m';
    return '${m}m';
  }

  bool get isMovie => type == 'Movie';
  bool get isSeries => type == 'Series';
  bool get isEpisode => type == 'Episode';
  bool get isSeason => type == 'Season';

  @override
  String toString() => 'MediaItem($type: $name [$id])';
}

class UserData {
  final double? playedPercentage;
  final int? playbackPositionTicks;
  final bool played;
  final bool isFavorite;
  final int playCount;

  const UserData({
    this.playedPercentage,
    this.playbackPositionTicks,
    this.played = false,
    this.isFavorite = false,
    this.playCount = 0,
  });

  factory UserData.fromJson(Map<String, dynamic> json) {
    return UserData(
      playedPercentage: (json['PlayedPercentage'] as num?)?.toDouble(),
      playbackPositionTicks: json['PlaybackPositionTicks'] as int?,
      played: json['Played'] as bool? ?? false,
      isFavorite: json['IsFavorite'] as bool? ?? false,
      playCount: json['PlayCount'] as int? ?? 0,
    );
  }

  /// Resume position in seconds
  int? get resumePositionSeconds => playbackPositionTicks != null
      ? (playbackPositionTicks! / 10000000).round()
      : null;
}

class PersonInfo {
  final String id;
  final String name;
  final String type;
  final String? role;

  const PersonInfo({
    required this.id,
    required this.name,
    required this.type,
    this.role,
  });

  factory PersonInfo.fromJson(Map<String, dynamic> json) {
    return PersonInfo(
      id: json['Id'] as String,
      name: json['Name'] as String,
      type: json['Type'] as String,
      role: json['Role'] as String?,
    );
  }
}

class MediaSource {
  final String id;
  final String? name;
  final String protocol;
  final String? container;
  final int? size;
  final bool? supportsDirectPlay;
  final bool? supportsDirectStream;
  final bool? supportsTranscoding;
  final List<MediaStream> mediaStreams;

  const MediaSource({
    required this.id,
    this.name,
    this.protocol = 'Http',
    this.container,
    this.size,
    this.supportsDirectPlay,
    this.supportsDirectStream,
    this.supportsTranscoding,
    this.mediaStreams = const [],
  });

  factory MediaSource.fromJson(Map<String, dynamic> json) {
    return MediaSource(
      id: json['Id'] as String,
      name: json['Name'] as String?,
      protocol: json['Protocol'] as String? ?? 'Http',
      container: json['Container'] as String?,
      size: json['Size'] as int?,
      supportsDirectPlay: json['SupportsDirectPlay'] as bool?,
      supportsDirectStream: json['SupportsDirectStream'] as bool?,
      supportsTranscoding: json['SupportsTranscoding'] as bool?,
      mediaStreams: (json['MediaStreams'] as List<dynamic>?)
              ?.map((e) => MediaStream.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}

class MediaStream {
  final int index;
  final String type; // Video, Audio, Subtitle
  final String? codec;
  final String? language;
  final String? displayTitle;
  final bool? isDefault;
  final bool? isForced;

  const MediaStream({
    required this.index,
    required this.type,
    this.codec,
    this.language,
    this.displayTitle,
    this.isDefault,
    this.isForced,
  });

  factory MediaStream.fromJson(Map<String, dynamic> json) {
    return MediaStream(
      index: json['Index'] as int,
      type: json['Type'] as String,
      codec: json['Codec'] as String?,
      language: json['Language'] as String?,
      displayTitle: json['DisplayTitle'] as String?,
      isDefault: json['IsDefault'] as bool?,
      isForced: json['IsForced'] as bool?,
    );
  }
}
