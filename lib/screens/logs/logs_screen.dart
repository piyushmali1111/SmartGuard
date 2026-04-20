import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/logs_provider.dart';
import '../../models/log_entry.dart';

class LogsScreen extends ConsumerWidget {
  const LogsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filteredLogs = ref.watch(filteredLogsProvider);
    final currentFilter = ref.watch(logFilterProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          'Activity Logs',
          style: GoogleFonts.spaceGrotesk(
            fontSize: 18,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
        ),
        automaticallyImplyLeading: false,
      ),
      body: Column(
        children: [
          // Filter chips
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ['All', 'Door', 'Security', 'RFID'].map((filter) {
                  final isSelected = currentFilter == filter;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        ref.read(logFilterProvider.notifier).state = filter;
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.textPrimary
                              : AppColors.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.textPrimary
                                : AppColors.cardBorder,
                          ),
                        ),
                        child: Text(
                          filter,
                          style: GoogleFonts.spaceGrotesk(
                            fontSize: 13,
                            fontWeight:
                                isSelected ? FontWeight.w700 : FontWeight.w400,
                            color: isSelected
                                ? AppColors.primaryButtonText
                                : AppColors.textDim,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Logs list
          Expanded(
            child: filteredLogs.when(
              loading: () => const Center(
                child: CircularProgressIndicator(
                    color: AppColors.textPrimary),
              ),
              error: (e, _) => _buildError(e.toString()),
              data: (logs) {
                if (logs.isEmpty) {
                  return _buildEmpty();
                }
                return ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: logs.length,
                  separatorBuilder: (_, __) => const Divider(
                    color: AppColors.surface,
                    height: 1,
                  ),
                  itemBuilder: (context, index) {
                    return _LogItem(log: logs[index]);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.history_rounded,
              size: 48, color: AppColors.textMuted),
          const SizedBox(height: 16),
          Text(
            'No activity yet',
            style: GoogleFonts.spaceGrotesk(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Events will appear here as they happen',
            style: GoogleFonts.spaceGrotesk(
              fontSize: 13,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError(String error) {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(32),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.dangerTint,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.danger.withOpacity(0.3)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline,
                color: AppColors.danger, size: 40),
            const SizedBox(height: 16),
            Text(
              error,
              style: GoogleFonts.spaceGrotesk(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _LogItem extends StatelessWidget {
  final LogEntry log;

  const _LogItem({required this.log});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          // Icon container
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _iconBackground,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Text(_iconEmoji, style: const TextStyle(fontSize: 16)),
            ),
          ),

          const SizedBox(width: 12),

          // Event info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  log.eventDisplayName,
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  log.details.isNotEmpty
                      ? log.details
                      : 'via ${log.method}',
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 12,
                    color: AppColors.textDim,
                  ),
                ),
              ],
            ),
          ),

          // Timestamp
          Text(
            _formatTime(log.time),
            style: GoogleFonts.spaceGrotesk(
              fontSize: 11,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  String get _iconEmoji {
    switch (log.event.toUpperCase()) {
      case 'DOOR_OPENED':
        return '🔓';
      case 'DOOR_CLOSED':
        return '🔐';
      case 'INTRUSION':
        return '⚠️';
      case 'UNAUTHORIZED_RFID':
        return '🚫';
      case 'SAFETY_LOCK':
        return '🔒';
      case 'RFID_SCAN':
        return '📱';
      case 'AUTH_FAILED':
        return '❌';
      default:
        return '📋';
    }
  }

  Color get _iconBackground {
    switch (log.event.toUpperCase()) {
      case 'DOOR_OPENED':
        return AppColors.successTint;
      case 'DOOR_CLOSED':
        return AppColors.surface;
      case 'INTRUSION':
      case 'UNAUTHORIZED_RFID':
      case 'AUTH_FAILED':
        return AppColors.dangerTint;
      case 'SAFETY_LOCK':
        return AppColors.warningTint;
      case 'RFID_SCAN':
        return AppColors.surface;
      default:
        return AppColors.surface;
    }
  }

  String _formatTime(int timestamp) {
    if (timestamp == 0) return '--';
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dateDay = DateTime(date.year, date.month, date.day);

    if (dateDay == today) {
      return DateFormat('HH:mm').format(date);
    } else if (dateDay == today.subtract(const Duration(days: 1))) {
      return 'Yesterday';
    } else {
      return DateFormat('MMM d').format(date);
    }
  }
}
