import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../services/history_service.dart';
import '../services/language_service.dart';
import '../services/tts_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_strings.dart';
import '../widgets/animated_background.dart';
import '../widgets/glass_card.dart';
import 'dart:ui' as ui;

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageService>().language;
    final history = context.watch<HistoryService>();
    final tts = context.read<TtsService>();
    final records = history.records;
    final isRtl = lang == 'ar';

    return AnimatedBackground(
      child: SafeArea(
        child: Directionality(
        textDirection: isRtl ? ui.TextDirection.rtl : ui.TextDirection.ltr,

          child: Column(
            children: [
              _buildTopBar(context, lang, history, records.isEmpty),
              Expanded(
                child: records.isEmpty
                    ? _buildEmpty(lang)
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 8,
                        ),
                        itemCount: records.length,
                        itemBuilder: (context, index) {
                          final rec = records[index];
                          return _HistoryTile(
                            record: rec,
                            lang: lang,
                            index: index,
                            onPlay: () async {
                              HapticFeedback.lightImpact();
                              final text = AppStrings.speakResult(
                                rec.denomination,
                                lang,
                              );
                              await tts.speakInLang(text, lang);
                            },
                            onDelete: () {
                              HapticFeedback.mediumImpact();
                              history.removeRecord(index);
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(
    BuildContext context,
    String lang,
    HistoryService history,
    bool isEmpty,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Row(
        children: [
          Text(
            AppStrings.get('history_title', lang),
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const Spacer(),
          if (!isEmpty)
            GestureDetector(
              onTap: () => _confirmClear(context, lang, history),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.red.withOpacity(0.12),
                  border: Border.all(color: Colors.red.withOpacity(0.25)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.delete_outline_rounded,
                        color: Colors.redAccent, size: 16),
                    const SizedBox(width: 6),
                    Text(
                      AppStrings.get('clear_history', lang),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Colors.redAccent,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEmpty(String lang) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surfaceLight,
              border: Border.all(color: AppColors.border),
            ),
            child: const Icon(
              Icons.history_rounded,
              color: AppColors.textMuted,
              size: 38,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            AppStrings.get('no_history', lang),
            style: const TextStyle(
              fontSize: 16,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms);
  }

  Future<void> _confirmClear(
    BuildContext context,
    String lang,
    HistoryService history,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.border),
        ),
        title: Text(
          AppStrings.get('clear_history', lang),
          style: const TextStyle(color: AppColors.textPrimary, fontSize: 18),
        ),
        content: Text(
          lang == 'ar'
              ? 'لا يمكن التراجع عن هذا الإجراء.'
              : lang == 'fr'
                  ? 'Cette action est irréversible.'
                  : 'This action cannot be undone.',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              AppStrings.get('cancel', lang),
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              lang == 'ar' ? 'مسح' : lang == 'fr' ? 'Effacer' : 'Clear',
              style: const TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) await history.clearAll();
  }
}

class _HistoryTile extends StatelessWidget {
  final ScanRecord record;
  final String lang;
  final int index;
  final VoidCallback onPlay;
  final VoidCallback onDelete;

  const _HistoryTile({
    required this.record,
    required this.lang,
    required this.index,
    required this.onPlay,
    required this.onDelete,
  });

  String _formatTime(DateTime dt, String lang) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final recordDay = DateTime(dt.year, dt.month, dt.day);
    final time = DateFormat('hh:mm a').format(dt);

    if (recordDay == today) {
      return '${AppStrings.get('today', lang)}, $time';
    } else if (recordDay == today.subtract(const Duration(days: 1))) {
      return '${AppStrings.get('yesterday', lang)}, $time';
    }
    return DateFormat('MMM d, hh:mm a').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        borderRadius: 18,
        child: Row(
          children: [
            Container(
              width: 52,
              height: 34,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                gradient: AppColors.primaryGradient,
              ),
              child: Center(
                child: Text(
                  record.denomination,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${record.denomination} ${AppStrings.get('dinars', lang)}',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _formatTime(record.timestamp, lang),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: onPlay,
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppColors.primaryGradient,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.accent.withOpacity(0.3),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ),
            const SizedBox(width: 10),
            GestureDetector(
              onTap: onDelete,
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.red.withOpacity(0.1),
                  border: Border.all(color: Colors.red.withOpacity(0.2)),
                ),
                child: const Icon(
                  Icons.delete_outline_rounded,
                  color: Colors.redAccent,
                  size: 20,
                ),
              ),
            ),
          ],
        ),
      ),
    )
        .animate()
        .fadeIn(delay: Duration(milliseconds: 50 * index))
        .slideX(begin: 0.1);
  }
}