import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../services/language_service.dart';
import '../services/tts_service.dart';
import '../services/history_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_strings.dart';
import '../widgets/animated_background.dart';
import '../widgets/glass_card.dart';
import '../widgets/scan_button.dart';
import 'camera_screen.dart';
import 'main_shell_screen.dart';

class HomeScreen extends StatefulWidget {
  // Shell passes itself so HomeScreen can register its key handlers
  final MainShellScreenState? shellState;

  const HomeScreen({super.key, this.shellState});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // 0 = scan button, 1 = last result; -1 = nothing focused
  int _srFocus = -1;

  // Elements: 0=scan, 1=hear last result
  static const int _elementCount = 2;

  @override
  void initState() {
    super.initState();
    // Register handlers + an onEnter hook so the shell can re-register us
    // after a tab switch clears the stale callbacks.
    _registerWithShell();
    WidgetsBinding.instance.addPostFrameCallback((_) => _announceScreen());
  }

  @override
  void didUpdateWidget(HomeScreen old) {
    super.didUpdateWidget(old);
    if (old.shellState != widget.shellState) {
      _registerWithShell();
    }
  }

  /// Registers up/down handlers AND an onEnter callback with the shell.
  /// The shell calls onEnter every time Volume Down enters HomeScreen,
  /// ensuring handlers are always fresh even after a tab switch cleared them.
  void _registerWithShell() {
    widget.shellState?.registerScreenHandlers(
      onUp: _srNext,
      onDown: _srActivate,
      onEnter: _registerWithShell, // re-register on every entry
    );
  }

  Future<void> _announceScreen() async {
    if (!mounted) return;
    final lang = context.read<LanguageService>().language;
    final tts = context.read<TtsService>();
    await tts.setLanguage(lang);
    await Future.delayed(const Duration(milliseconds: 400));
    await tts.speakInLang(AppStrings.get('sr_home_screen', lang), lang);
  }

  void _srNext() {
    final lang = context.read<LanguageService>().language;
    final tts = context.read<TtsService>();
    final history = context.read<HistoryService>();
    final last = history.lastRecord;

    setState(() => _srFocus = (_srFocus + 1) % _elementCount);
    HapticFeedback.selectionClick();

    final labels = [
      AppStrings.get('sr_scan_button', lang),
      last != null
          ? '${AppStrings.get('tap_to_hear', lang)}. ${last.denomination} ${AppStrings.get('dinars', lang)}'
          : AppStrings.get('sr_no_history', lang),
    ];
    tts.speakInLang(labels[_srFocus], lang);
  }

  void _srActivate() {
    final lang = context.read<LanguageService>().language;
    final tts = context.read<TtsService>();
    final history = context.read<HistoryService>();
    final last = history.lastRecord;

    HapticFeedback.mediumImpact();
    if (_srFocus == 0) {
      _openCamera(context, lang);
    } else if (_srFocus == 1 && last != null) {
      tts.speakInLang(AppStrings.speakResult(last.denomination, lang), lang);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageService>().language;
    final history = context.watch<HistoryService>();
    final tts = context.read<TtsService>();
    final last = history.lastRecord;

    return AnimatedBackground(
      child: SafeArea(
        child: Column(
          children: [
            _buildTopBar(lang),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  children: [
                    const SizedBox(height: 32),
                    _buildWelcomeBanner(lang),
                    const SizedBox(height: 52),
                    _buildCenterScan(context, lang, _srFocus == 0),
                    const SizedBox(height: 48),
                    _buildLastResult(context, lang, tts, last, _srFocus == 1),
                    const SizedBox(height: 36),
                    _buildFeatureTiles(lang),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(String lang) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        children: [
          Container(
            width: 42, height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppColors.primaryGradient,
              boxShadow: [BoxShadow(color: AppColors.accent.withOpacity(0.4), blurRadius: 12)],
            ),
            child: const Icon(Icons.remove_red_eye_rounded, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Text(AppStrings.get('app_name', lang),
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const Spacer(),
          Container(
            width: 42, height: 42,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: AppColors.surfaceLight,
              border: Border.all(color: AppColors.border),
            ),
            child: const Icon(Icons.notifications_none_rounded, color: AppColors.textSecondary, size: 22),
          ),
        ],
      ),
    );
  }

  Widget _buildWelcomeBanner(String lang) {
    return GlassCard(
      padding: const EdgeInsets.all(24),
      borderRadius: 24,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppStrings.get('scan_banknote', lang),
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary, height: 1.2)),
                const SizedBox(height: 8),
                Text(AppStrings.get('point_camera', lang),
                    style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.5)),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Container(
            width: 60, height: 60,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppColors.primaryGradient,
              boxShadow: [BoxShadow(color: AppColors.accent.withOpacity(0.3), blurRadius: 16)],
            ),
            child: const Icon(Icons.currency_exchange, color: Colors.white, size: 28),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 500.ms).slideY(begin: 0.2);
  }

  Widget _buildCenterScan(BuildContext context, String lang, bool srFocused) {
    return Column(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: srFocused
              ? BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.accent, width: 3),
                  boxShadow: [BoxShadow(color: AppColors.accent.withOpacity(0.4),
                      blurRadius: 20, spreadRadius: 4)],
                )
              : const BoxDecoration(),
          child: ScanButton(onTap: () => _openCamera(context, lang)),
        ),
        const SizedBox(height: 20),
        Text(AppStrings.get('tap_to_scan', lang),
            style: const TextStyle(fontSize: 16, color: AppColors.textSecondary, letterSpacing: 0.3),
            textAlign: TextAlign.center)
            .animate().fadeIn(delay: 400.ms),
      ],
    );
  }

  Widget _buildLastResult(BuildContext context, String lang,
      TtsService tts, dynamic last, bool srFocused) {
    return GestureDetector(
      onTap: () async {
        HapticFeedback.lightImpact();
        if (last != null) {
          await tts.speakInLang(AppStrings.speakResult(last.denomination, lang), lang);
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        height: 72,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: AppColors.surfaceLight,
          border: Border.all(
              color: srFocused ? AppColors.accent : AppColors.border,
              width: srFocused ? 2 : 1),
          boxShadow: srFocused
              ? [BoxShadow(color: AppColors.accent.withOpacity(0.3), blurRadius: 12)]
              : null,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Row(
          children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: last != null ? AppColors.primaryGradient : null,
                color: last == null ? AppColors.glassWhite : null,
              ),
              child: Icon(Icons.volume_up_rounded,
                  color: last != null ? Colors.white : AppColors.textMuted, size: 22),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(AppStrings.get('tap_to_hear', lang),
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary)),
                  if (last != null)
                    Text('${last.denomination} ${AppStrings.get('dinars', lang)}',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary))
                  else
                    Text(AppStrings.get('no_result_yet', lang),
                        style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
          ],
        ),
      ),
    ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.2);
  }

  Widget _buildFeatureTiles(String lang) {
    final features = [
      _Feature(icon: Icons.accessibility_new_rounded,
          label: AppStrings.get('accessibility', lang),
          desc: AppStrings.get('accessibility_desc', lang), color: AppColors.accent),
      _Feature(icon: Icons.wifi_off_rounded,
          label: AppStrings.get('offline', lang),
          desc: AppStrings.get('offline_desc', lang), color: const Color(0xFFFF9F00)),
      _Feature(icon: Icons.lock_outline_rounded,
          label: AppStrings.get('privacy', lang),
          desc: AppStrings.get('privacy_desc', lang), color: AppColors.success),
    ];
    return Row(
      children: features.asMap().entries.map((e) => Expanded(
        child: Padding(
          padding: EdgeInsets.only(right: e.key < features.length - 1 ? 10 : 0),
          child: _FeatureTile(feature: e.value)
              .animate()
              .fadeIn(delay: Duration(milliseconds: 500 + e.key * 100))
              .slideY(begin: 0.3),
        ),
      )).toList(),
    );
  }

  void _openCamera(BuildContext context, String lang) {
    Navigator.of(context).push(PageRouteBuilder(
      pageBuilder: (_, __, ___) => const CameraScreen(),
      transitionsBuilder: (_, anim, __, child) => SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
            .animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
        child: child,
      ),
      transitionDuration: const Duration(milliseconds: 400),
    ));
  }
}

class _Feature {
  final IconData icon;
  final String label;
  final String desc;
  final Color color;
  const _Feature({required this.icon, required this.label,
      required this.desc, required this.color});
}

class _FeatureTile extends StatelessWidget {
  final _Feature feature;
  const _FeatureTile({required this.feature});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: AppColors.surfaceLight,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38, height: 38,
            decoration: BoxDecoration(
                shape: BoxShape.circle, color: feature.color.withOpacity(0.15)),
            child: Icon(feature.icon, color: feature.color, size: 20),
          ),
          const SizedBox(height: 10),
          Text(feature.label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary)),
          const SizedBox(height: 4),
          Text(feature.desc,
              style: const TextStyle(fontSize: 10, color: AppColors.textSecondary, height: 1.4)),
        ],
      ),
    );
  }
}