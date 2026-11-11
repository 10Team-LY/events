class EventCountdownFormatter {
  /// Formats the countdown or elapsed time based on event start, endsAt, and status.
  /// Respects Arabic duals/plurals when [isArabic] is true.
  static String format({
    required DateTime date,
    DateTime? endsAt,
    required String status,
    DateTime? now,
    bool isArabic = true,
  }) {
    final current = now ?? DateTime.now();
    final normalizedStatus = status.toLowerCase();

    if (normalizedStatus == 'cancelled') {
      return isArabic ? 'ملغاة' : 'Cancelled';
    }

    if (normalizedStatus == 'live') {
      if (endsAt != null) {
        final diff = endsAt.difference(current);
        if (diff.isNegative || diff.inMinutes <= 0) {
          return isArabic ? 'جارٍ الآن' : 'Live now';
        }
        final timeStr = _formatDuration(diff, isArabic);
        return isArabic ? 'جارٍ الآن · ينتهي خلال $timeStr' : 'Live now · ends in $timeStr';
      }
      return isArabic ? 'جارٍ الآن' : 'Live now';
    }

    if (normalizedStatus == 'upcoming') {
      final diff = date.difference(current);
      if (diff.isNegative || diff.inMinutes <= 0) {
        return isArabic ? 'يبدأ قريباً' : 'Starts soon';
      }
      final timeStr = _formatDuration(diff, isArabic);
      return isArabic ? 'يبدأ خلال $timeStr' : 'Starts in $timeStr';
    }

    if (normalizedStatus == 'finished') {
      final finishedAt = endsAt ?? date;
      final diff = current.difference(finishedAt);
      if (diff.isNegative || diff.inMinutes <= 0) {
        return isArabic ? 'انتهت الفعالية' : 'Event ended';
      }
      final timeStr = _formatDuration(diff, isArabic);
      return isArabic ? 'انتهى منذ $timeStr' : 'Ended $timeStr ago';
    }

    return '';
  }

  static String _formatDuration(Duration diff, bool isArabic) {
    final days = diff.inDays;
    final hours = diff.inHours % 24;
    final minutes = diff.inMinutes % 60;

    if (days >= 1) {
      if (isArabic) {
        final daysStr = _formatArabicDays(days);
        if (hours > 0) {
          final hoursStr = _formatArabicHours(hours);
          return '$daysStr و $hoursStr';
        }
        return daysStr;
      } else {
        if (hours > 0) {
          return '${days}d ${hours}h';
        }
        return '${days}d';
      }
    }

    if (diff.inHours >= 1) {
      if (isArabic) {
        final hoursStr = _formatArabicHours(diff.inHours);
        if (minutes > 0) {
          final minsStr = _formatArabicMinutes(minutes);
          return '$hoursStr و $minsStr';
        }
        return hoursStr;
      } else {
        if (minutes > 0) {
          return '${diff.inHours}h ${minutes}m';
        }
        return '${diff.inHours}h';
      }
    }

    final mins = diff.inMinutes <= 0 ? 1 : diff.inMinutes;
    if (isArabic) {
      return _formatArabicMinutes(mins);
    }
    return '${mins}m';
  }

  static String _formatArabicDays(int count) {
    if (count == 1) return 'يوم';
    if (count == 2) return 'يومين';
    if (count >= 3 && count <= 10) return '$count أيام';
    return '$count يوماً';
  }

  static String _formatArabicHours(int count) {
    if (count == 1) return 'ساعة';
    if (count == 2) return 'ساعتين';
    if (count >= 3 && count <= 10) return '$count ساعات';
    return '$count ساعة';
  }

  static String _formatArabicMinutes(int count) {
    if (count == 1) return 'دقيقة';
    if (count == 2) return 'دقيقتين';
    if (count >= 3 && count <= 10) return '$count دقائق';
    return '$count دقيقة';
  }
}

