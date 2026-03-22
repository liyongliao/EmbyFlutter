// ============================================================
// Responsive Grid Helper
// ============================================================
import 'package:flutter/widgets.dart';

class ResponsiveGrid {
  /// Returns the number of columns based on screen width
  static int columns(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width >= 1280) return 6;
    if (width >= 960) return 5;
    if (width >= 700) return 4;
    if (width >= 500) return 3;
    return 2;
  }

  static int sectionColumns(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width >= 1280) return 8;
    if (width >= 700) return 5;
    return 3;
  }
}

// Format duration in seconds to human-readable
String formatDuration(int? seconds) {
  if (seconds == null) return '';
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  if (h > 0) return '${h}h ${m}m';
  return '${m}m';
}

// Format ticks to seconds
int ticksToSeconds(int ticks) => (ticks / 10000000).round();

int secondsToTicks(int seconds) => seconds * 10000000;

// Format file size
String formatFileSize(int bytes) {
  if (bytes < 1024) return '${bytes}B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)}KB';
  if (bytes < 1024 * 1024 * 1024) {
    return '${(bytes / 1024 / 1024).toStringAsFixed(1)}MB';
  }
  return '${(bytes / 1024 / 1024 / 1024).toStringAsFixed(2)}GB';
}
