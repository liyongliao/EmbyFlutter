// ============================================================
// API Path Constants
// ============================================================
class ApiPaths {
  static const String authenticateByName = '/Users/AuthenticateByName';
  static const String publicInfo = '/System/Info/Public';

  static String userViews(String userId) => '/Users/$userId/Views';
  static String userItems(String userId) => '/Users/$userId/Items';
  static String resumeItems(String userId) => '/Users/$userId/Items/Resume';
  static String latestItems(String userId, String parentId) =>
      '/Users/$userId/Items/Latest?ParentId=$parentId';
  static String itemInfo(String userId, String itemId) =>
      '/Users/$userId/Items/$itemId';
  static String seasons(String userId, String seriesId) =>
      '/Shows/$seriesId/Seasons?UserId=$userId&Fields=Overview,Genres,People';
  static String episodes(String userId, String seriesId, String seasonId) =>
      '/Shows/$seriesId/Episodes?UserId=$userId&SeasonId=$seasonId&Fields=Overview,MediaSources';
  static String playbackInfo(String itemId) =>
      '/Items/$itemId/PlaybackInfo';
  static String sessionPlaying = '/Sessions/Playing';
  static String sessionProgress = '/Sessions/Playing/Progress';
  static String sessionStopped = '/Sessions/Playing/Stopped';

  // Image URL builder
  static String primaryImage(
    String baseUrl,
    String itemId, {
    int? maxWidth,
    int? quality,
  }) {
    var url = '$baseUrl/Items/$itemId/Images/Primary';
    final params = <String>[];
    if (maxWidth != null) params.add('maxWidth=$maxWidth');
    if (quality != null) params.add('quality=$quality');
    if (params.isNotEmpty) url += '?${params.join('&')}';
    return url;
  }

  static String backdropImage(String baseUrl, String itemId, {int? maxWidth}) {
    var url = '$baseUrl/Items/$itemId/Images/Backdrop/0';
    if (maxWidth != null) url += '?maxWidth=$maxWidth';
    return url;
  }

  // Stream URL builders
  static String hlsStreamUrl(
    String baseUrl,
    String itemId,
    String mediaSourceId,
    String apiKey,
  ) =>
      '$baseUrl/Videos/$itemId/master.m3u8'
      '?MediaSourceId=$mediaSourceId'
      '&api_key=$apiKey'
      '&VideoCodec=h264'
      '&AudioCodec=aac'
      '&SubtitleMethod=Hls';

  static String directStreamUrl(
    String baseUrl,
    String itemId,
    String mediaSourceId,
    String apiKey,
    String container,
  ) =>
      '$baseUrl/Videos/$itemId/stream.$container'
      '?MediaSourceId=$mediaSourceId'
      '&Static=true'
      '&api_key=$apiKey';
}
