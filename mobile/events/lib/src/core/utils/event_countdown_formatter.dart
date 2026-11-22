class EventCountdownFormatter {
  EventCountdownFormatter._();

  static String format(DateTime eventDate, {required bool isArabic}) {
    final now = DateTime.now();
    final difference = eventDate.difference(now);

    if (difference.isNegative) {
      return isArabic ? 'جارية الآن' : 'Happening now';
    }

    final days = difference.inDays;
    final hours = difference.inHours % 24;
    final minutes = difference.inMinutes % 60;

    if (days > 1) {
      return isArabic ? 'تبدأ خلال $days أيام' : 'Starts in $days days';
    } else if (days == 1) {
      return isArabic ? 'تبدأ غداً' : 'Starts tomorrow';
    } else if (hours > 0) {
      return isArabic ? 'تبدأ خلال $hours س $minutes د' : 'Starts in ${hours}h ${minutes}m';
    } else if (minutes > 0) {
      return isArabic ? 'تبدأ خلال $minutes دقيقة' : 'Starts in ${minutes}m';
    } else {
      return isArabic ? 'تبدأ الآن' : 'Starting now';
    }
  }

  static String formatShift(DateTime? start, DateTime? end, {required bool isArabic}) {
    if (start == null) return '';
    final now = DateTime.now();

    if (end != null && now.isAfter(end)) {
      return isArabic ? 'انتهت الوردية' : 'Shift ended';
    }

    if (now.isAfter(start) && (end == null || now.isBefore(end))) {
      return isArabic ? 'أنت في الوردية الآن' : 'On shift now';
    }

    final diff = start.difference(now);
    final hours = diff.inHours;
    final minutes = diff.inMinutes % 60;

    if (hours > 0) {
      return isArabic ? 'تبدأ الوردية خلال $hours س $minutes د' : 'Shift starts in ${hours}h ${minutes}m';
    } else if (minutes > 0) {
      return isArabic ? 'تبدأ الوردية خلال $minutes د' : 'Shift starts in ${minutes}m';
    } else {
      return isArabic ? 'تبدأ الوردية الآن' : 'Shift starting now';
    }
  }
}
