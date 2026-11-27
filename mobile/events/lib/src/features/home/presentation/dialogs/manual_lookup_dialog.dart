import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../data/models/sync_models.dart';
import '../../data/repositories/dashboard_repository.dart';
import '../../data/services/check_in_sync_service.dart';

class ManualLookupDialog extends StatefulWidget {
  final int eventId;

  const ManualLookupDialog({super.key, required this.eventId});

  static Future<void> show(BuildContext context, int eventId) {
    return showDialog(
      context: context,
      builder: (ctx) => ManualLookupDialog(eventId: eventId),
    );
  }

  @override
  State<ManualLookupDialog> createState() => _ManualLookupDialogState();
}

class _ManualLookupDialogState extends State<ManualLookupDialog> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<GuestLookupItem> _results = [];
  bool _isLoading = false;
  String? _errorMessage;

  Future<void> _performSearch(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        _results = [];
        _isLoading = false;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final repo = context.read<DashboardRepository>();
      final results = await repo.lookupGuests(
        eventId: widget.eventId,
        query: query.trim(),
      );
      if (mounted) {
        setState(() {
          _results = results;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Lookup failed: $e';
        });
      }
    }
  }

  Future<void> _confirmCheckIn(GuestLookupItem guest) async {
    final syncService = context.read<CheckInSyncService>();
    final outcome = await syncService.recordTicketScan(
      eventId: widget.eventId,
      qrToken: guest.qrToken,
      companionsCount: guest.allowedCompanions,
    );

    if (mounted) {
      if (outcome.isValid) {
        AppToast.success(context, 'Checked in: ${guest.name}');
        Navigator.pop(context);
      } else {
        AppToast.error(context, outcome.message ?? 'Check-in failed');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF242526) : Colors.white;
    final textPrimary = isDark
        ? const Color(0xFFE4E6EB)
        : const Color(0xFF050505);
    final textSecondary = isDark
        ? const Color(0xFFB0B3B8)
        : const Color(0xFF65676B);
    final borderCol = isDark
        ? const Color(0xFF3E4042)
        : const Color(0xFFE4E6EB);

    return Dialog(
      backgroundColor: cardBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.person_search_rounded,
                      color: Color(0xFF8B6BF7),
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Manual Gate Lookup',
                      style: TextStyle(
                        color: textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: Icon(Icons.close_rounded, color: textSecondary),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 12),
            AppTextField(
              name: "search",
              controller: _searchCtrl,
              hintText: 'Search by guest name or phone...',
              prefixIcon: Icons.search_rounded,
              onChanged: (val) {
                if (val == null) return;
                _performSearch(val);
              },
            ),
            const SizedBox(height: 12),
            if (_isLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_errorMessage != null)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  _errorMessage!,
                  style: const TextStyle(
                    color: Color(0xFFE74C3C),
                    fontSize: 12,
                  ),
                ),
              )
            else if (_results.isEmpty && _searchCtrl.text.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    'No guests found matching search.',
                    style: TextStyle(color: textSecondary, fontSize: 13),
                  ),
                ),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 280),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _results.length,
                  separatorBuilder: (_, _) =>
                      Divider(color: borderCol, height: 10),
                  itemBuilder: (ctx, index) {
                    final guest = _results[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: const Color(
                          0xFF8B6BF7,
                        ).withValues(alpha: 0.15),
                        child: Text(
                          guest.name.isNotEmpty
                              ? guest.name[0].toUpperCase()
                              : 'G',
                          style: const TextStyle(
                            color: Color(0xFF8B6BF7),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      title: Text(
                        guest.name,
                        style: TextStyle(
                          color: textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Text(
                        '${guest.phone} • Table: ${guest.tableNumber ?? "None"}',
                        style: TextStyle(color: textSecondary, fontSize: 12),
                      ),
                      trailing: guest.isCheckedIn
                          ? Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(
                                  0xFF00B894,
                                ).withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'Checked In',
                                style: TextStyle(
                                  color: Color(0xFF00B894),
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            )
                          : ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF8B6BF7),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              onPressed: () => _confirmCheckIn(guest),
                              child: const Text(
                                'Check In',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
