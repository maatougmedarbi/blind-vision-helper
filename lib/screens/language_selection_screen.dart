import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../services/language_service.dart';
import '../services/tts_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_strings.dart';
import '../widgets/animated_background.dart';
import 'main_shell_screen.dart';

class LanguageSelectionScreen extends StatefulWidget {
  const LanguageSelectionScreen({super.key});

  @override
  State<LanguageSelectionScreen> createState() =>
      _LanguageSelectionScreenState();
}

class _LanguageSelectionScreenState extends State<LanguageSelectionScreen> {
  String? _selected;
  bool _navigating = false;

  final List<_LangOption> _langs = const [
    _LangOption('en', 'English', 'EN', '🇬🇧'),
    _LangOption('fr', 'Français', 'FR', '🇫🇷'),
    _LangOption('ar', 'العربية', 'AR', '🇹🇳'),
  ];

  Future<void> _selectLanguage(String lang) async {
    if (_navigating) return;
    setState(() => _selected = lang);
    HapticFeedback.mediumImpact();

    final tts = context.read<TtsService>();
    final langService = context.read<LanguageService>();
    await langService.setLanguage(lang);
    await tts.setLanguage(lang);

    final msg = AppStrings.get('lang_selected', lang);
    await tts.speak(msg);
    await Future.delayed(const Duration(milliseconds: 1200));

    if (!mounted) return;
    _navigating = true;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const MainShellScreen(),
        transitionsBuilder: (_, anim, __, child) => FadeTransition(
          opacity: anim,
          child: child,
        ),
        transitionDuration: const Duration(milliseconds: 600),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              children: [
                const SizedBox(height: 60),
                _buildHeader(),
                const SizedBox(height: 56),
                ..._langs.asMap().entries.map(
                  (entry) => _buildLangTile(entry.value, entry.key),
                ),
                const Spacer(),
                _buildFooter(),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: AppColors.primaryGradient,
            boxShadow: [
              BoxShadow(
                color: AppColors.accent.withOpacity(0.4),
                blurRadius: 30,
                spreadRadius: 5,
              ),
            ],
          ),
          child: const Icon(
            Icons.remove_red_eye_rounded,
            color: Colors.white,
            size: 42,
          ),
        ).animate().fadeIn(duration: 600.ms).scale(begin: const Offset(0.6, 0.6)),
        const SizedBox(height: 20),
        Text(
          'BVision',
          style: TextStyle(
            fontSize: 36,
            fontWeight: FontWeight.w700,
            foreground: Paint()
              ..shader = const LinearGradient(
                colors: [AppColors.accent, AppColors.accentPurple],
              ).createShader(const Rect.fromLTWH(0, 0, 220, 50)),
          ),
        ).animate().fadeIn(delay: 200.ms, duration: 500.ms).slideY(begin: 0.3),
        const SizedBox(height: 10),
        Text(
          'Banknote Recognition for the Blind',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 15,
            color: AppColors.textSecondary,
            letterSpacing: 0.2,
          ),
        ).animate().fadeIn(delay: 350.ms, duration: 500.ms),
        const SizedBox(height: 32),
        Text(
          'Select Language',
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ).animate().fadeIn(delay: 450.ms),
      ],
    );
  }

  Widget _buildLangTile(_LangOption option, int index) {
    final isSelected = _selected == option.code;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: GestureDetector(
        onTap: () => _selectLanguage(option.code),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          height: 76,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: isSelected ? AppColors.primaryGradient : null,
            color: isSelected ? null : AppColors.surfaceLight,
            border: Border.all(
              color: isSelected
                  ? Colors.transparent
                  : AppColors.border,
              width: 1.5,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: AppColors.accent.withOpacity(0.35),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ]
                : [],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            children: [
              Text(option.flag, style: const TextStyle(fontSize: 28)),
              const SizedBox(width: 18),
              Expanded(
                child: Text(
                  option.label,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: isSelected
                        ? Colors.white
                        : AppColors.textPrimary,
                  ),
                ),
              ),
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected
                      ? Colors.white.withOpacity(0.2)
                      : AppColors.glassWhite,
                ),
                child: Center(
                  child: Text(
                    option.badge,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: isSelected
                          ? Colors.white
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      )
          .animate()
          .fadeIn(delay: Duration(milliseconds: 500 + index * 120))
          .slideX(begin: 0.2),
    );
  }

  Widget _buildFooter() {
    return Text(
      'Tap a language to continue',
      style: TextStyle(
        color: AppColors.textMuted,
        fontSize: 14,
        letterSpacing: 0.3,
      ),
    ).animate().fadeIn(delay: 900.ms);
  }
}

class _LangOption {
  final String code;
  final String label;
  final String badge;
  final String flag;
  const _LangOption(this.code, this.label, this.badge, this.flag);
}