import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../l10n/app_localizations.dart';
import '../database/app_database.dart';
import '../theme/app_colors.dart';

/// Lightweight subtitle widget displaying relative data freshness from local SQLite sync metadata.
/// Stream-driven with zero network polling or latency.
class SyncFreshnessSubtitle extends StatelessWidget {
  final Color? color;

  const SyncFreshnessSubtitle({super.key, this.color});

  String _formatRelativeTime(
    DateTime time,
    AppLocalizations l10n,
    bool isArabic,
  ) {
    final diff = DateTime.now().difference(time);
    if (diff.inSeconds < 60) {
      return isArabic ? 'تم التحديث للتو' : 'Updated just now';
    }
    if (diff.inMinutes < 60) {
      final m = diff.inMinutes;
      return isArabic ? 'محدّث منذ $m دقيقة' : 'Updated ${m}m ago';
    }
    if (diff.inHours < 24) {
      final h = diff.inHours;
      return isArabic ? 'محدّث منذ $h ساعة' : 'Updated ${h}h ago';
    }
    final d = diff.inDays;
    return isArabic ? 'محدّث منذ $d يوم' : 'Updated ${d}d ago';
  }

  @override
  Widget build(BuildContext context) {
    final db = Provider.of<AppDatabase?>(context, listen: false);
    if (db == null) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final textColor = color ?? context.colors.textSecondary;

    return StreamBuilder<LocalSyncMetadata?>(
      stream: db.watchSyncMetadata(),
      builder: (context, snapshot) {
        final lastSynced =
            snapshot.data?.lastSyncAt ?? snapshot.data?.lastBootstrapAt;
        if (lastSynced == null) {
          return Text(
            l10n?.sqliteLocalFirstReady ?? 'Local-First SQLite Ready',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.normal,
              color: textColor.withValues(alpha: 0.8),
            ),
          );
        }

        final freshness = _formatRelativeTime(lastSynced, l10n!, isArabic);
        return Text(
          freshness,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.normal,
            color: textColor.withValues(alpha: 0.8),
          ),
        );
      },
    );
  }
}
