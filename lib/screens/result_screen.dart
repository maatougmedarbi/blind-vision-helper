import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../services/language_service.dart';
import '../services/tts_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_strings.dart';
import '../widgets/animated_background.dart';
import '../widgets/glass_card.dart';
import '../widgets/gradient_button.dart';
import 'camera_screen.dart';

class ResultScreen extends StatefulWidget {
  final String denomination;
  final double confidence;
  final String imagePath;

  const ResultScreen({
    super.key,
    required this.denomination,
    required this.confidence,
    this.imagePath = '',
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _checkController;
  late Animation<double> _checkAnim;
  late FocusNode _focusNode;

  // Screen reader: 0 = speak again, 1 = scan another
  int _srFocus = -1;

  @override
  void initState() {
    super.initState();
    _checkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _checkAnim = CurvedAnimation(
      parent: _checkController,
      curve: Curves.elasticOut,
    );
    _focusNode = FocusNode();
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) _checkController.forward();
    });

    // Auto-speak result in the correct language
    WidgetsBinding.instance.addPostFrameCallback((_) => _autoSpeak());
  }

  Future<void> _autoSpeak() async {
    if (!mounted) return;
    final lang = context.read<LanguageService>().language;
    final tts = context.read<TtsService>();
    await tts.setLanguage(lang);
    await Future.delayed(const Duration(milliseconds: 500));
    final text = AppStrings.speakResult(widget.denomination, lang);
    await tts.speakInLang(text, lang);
  }

  @override
  void dispose() {
    _checkController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _speakAgain(BuildContext context) async {
    HapticFeedback.lightImpact();
    final lang = context.read<LanguageService>().language;
    final tts = context.read<TtsService>();
    final text = AppStrings.speakResult(widget.denomination, lang);
    await tts.speakInLang(text, lang);
  }

  void _scanAnother(BuildContext context) {
    HapticFeedback.mediumImpact();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const CameraScreen(),
        transitionsBuilder: (_, anim, __, child) => SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
          child: child,
        ),
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }

  Future<void> _srNext(String lang, TtsService tts) async {
    setState(() => _srFocus = (_srFocus + 1) % 2);
    HapticFeedback.selectionClick();
    final labels = [
      AppStrings.get('sr_speak_again', lang),
      AppStrings.get('sr_scan_another', lang),
    ];
    await tts.speakInLang(labels[_srFocus], lang);
  }

  Future<void> _srPrev(String lang, TtsService tts) async {
    setState(() => _srFocus = (_srFocus - 1 + 2) % 2);
    HapticFeedback.selectionClick();
    final labels = [
      AppStrings.get('sr_speak_again', lang),
      AppStrings.get('sr_scan_another', lang),
    ];
    await tts.speakInLang(labels[_srFocus], lang);
  }

  Future<void> _srActivate(BuildContext context) async {
    HapticFeedback.mediumImpact();
    if (_srFocus == 0) await _speakAgain(context);
    if (_srFocus == 1) _scanAnother(context);
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageService>().language;
    final tts = context.read<TtsService>();
    final isRtl = lang == 'ar';

    return KeyboardListener(
      focusNode: _focusNode..requestFocus(),
      autofocus: true,
      onKeyEvent: (event) {
        if (event is KeyDownEvent) {
          if (event.logicalKey == LogicalKeyboardKey.audioVolumeUp) {
            _srNext(lang, tts);
          } else if (event.logicalKey == LogicalKeyboardKey.audioVolumeDown) {
            _srPrev(lang, tts);
          } else if (event.logicalKey == LogicalKeyboardKey.select ||
              event.logicalKey == LogicalKeyboardKey.enter) {
            _srActivate(context);
          }
        }
      },
      child: Scaffold(
        body: AnimatedBackground(
          child: SafeArea(
            child: Directionality(
              textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  children: [
                    const SizedBox(height: 24),
                    _buildTopBar(context, lang),
                    const SizedBox(height: 40),
                    _buildSuccessIcon(),
                    const SizedBox(height: 32),
                    _buildResultCard(lang),
                    const SizedBox(height: 24),
                    _buildConfidenceBar(),
                    const Spacer(),
                    _buildActions(context, lang),
                    const SizedBox(height: 36),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context, String lang) {
    return Row(
      children: [
        GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: AppColors.surfaceLight,
              border: Border.all(color: AppColors.border),
            ),
            child: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: AppColors.textSecondary,
              size: 18,
            ),
          ),
        ),
        Expanded(
          child: Text(
            AppStrings.get('result', lang),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(width: 44),
      ],
    );
  }

  Widget _buildSuccessIcon() {
    return ScaleTransition(
      scale: _checkAnim,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 160,
            height: 160,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AppColors.success.withOpacity(0.2),
                  Colors.transparent,
                ],
              ),
            ),
          ),
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppColors.successGradient,
              boxShadow: [
                BoxShadow(
                  color: AppColors.success.withOpacity(0.45),
                  blurRadius: 36,
                  spreadRadius: 6,
                ),
              ],
            ),
            child: const Icon(Icons.check_rounded, color: Colors.white, size: 60),
          ),
        ],
      ),
    );
  }

  Widget _buildResultCard(String lang) {
    return GlassCard(
      padding: const EdgeInsets.all(28),
      borderRadius: 28,
      child: Column(
        children: [
          Text(
            AppStrings.get('detected', lang),
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
              letterSpacing: 0.8,
              fontWeight: FontWeight.w500,
            ),
          ).animate().fadeIn(delay: 400.ms),
          const SizedBox(height: 16),
          ShaderMask(
            shaderCallback: (bounds) =>
                AppColors.primaryGradient.createShader(bounds),
            child: Text(
              widget.denomination,
              style: const TextStyle(
                fontSize: 80,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                height: 1,
              ),
            ),
          ).animate().fadeIn(delay: 500.ms).scale(
                begin: const Offset(0.7, 0.7),
                delay: 500.ms,
                curve: Curves.elasticOut,
              ),
          const SizedBox(height: 8),
          Text(
            AppStrings.speakResult(widget.denomination, lang),
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ).animate().fadeIn(delay: 700.ms),
        ],
      ),
    ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.3);
  }

  Widget _buildConfidenceBar() {
    final pct = widget.confidence;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Confidence',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            Text(
              '${(pct * 100).toStringAsFixed(1)}%',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: pct,
            minHeight: 8,
            backgroundColor: AppColors.border,
            valueColor: const AlwaysStoppedAnimation<Color>(AppColors.success),
          ),
        ),
      ],
    ).animate().fadeIn(delay: 800.ms);
  }

  Widget _buildActions(BuildContext context, String lang) {
    return Column(
      children: [
        // Speak again button with SR focus ring
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: _srFocus == 0
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(32),
                  border: Border.all(color: AppColors.accent, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.accent.withOpacity(0.3),
                      blurRadius: 12,
                    )
                  ],
                )
              : const BoxDecoration(),
          child: GradientButton(
            label: AppStrings.get('speak_again', lang),
            icon: Icons.volume_up_rounded,
            height: 64,
            onTap: () => _speakAgain(context),
          ),
        ).animate().fadeIn(delay: 900.ms).slideY(begin: 0.3),
        const SizedBox(height: 16),
        // Scan another button with SR focus ring
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: _srFocus == 1
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(32),
                  border: Border.all(color: AppColors.accent, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.accent.withOpacity(0.3),
                      blurRadius: 12,
                    )
                  ],
                )
              : const BoxDecoration(),
          child: GestureDetector(
            onTap: () => _scanAnother(context),
            child: Container(
              height: 64,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(32),
                color: AppColors.surfaceLight,
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.camera_alt_rounded,
                      color: AppColors.textSecondary, size: 22),
                  const SizedBox(width: 10),
                  Text(
                    AppStrings.get('scan_another', lang),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ).animate().fadeIn(delay: 1000.ms).slideY(begin: 0.3),
      ],
    );
  }
}