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
import '../screens/language_selection_screen.dart';

class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    WidgetsBinding.instance.addPostFrameCallback((_) => _announceScreen());
  }

  Future<void> _announceScreen() async {
    if (!mounted) return;
    final lang = context.read<LanguageService>().language;
    final tts = context.read<TtsService>();
    await Future.delayed(const Duration(milliseconds: 300));
    await tts.speakInLang(AppStrings.get('sr_about_screen', lang), lang);
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageService>().language;
    final isRtl = lang == 'ar';

    return AnimatedBackground(
      child: SafeArea(
        child: Directionality(
          textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 24),
                _buildHeader(lang),
                const SizedBox(height: 28),
                _buildAppCard(lang),
                const SizedBox(height: 20),
                _buildFeatureSection(lang),
                const SizedBox(height: 20),
                _buildSupportedNotes(lang),
                const SizedBox(height: 20),
                _buildLanguageSwitch(context, lang),
                const SizedBox(height: 20),
                _buildFooter(lang),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(String lang) {
    return Text(
      AppStrings.get('about_title', lang),
      style: const TextStyle(
        fontSize: 26,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
      ),
    ).animate().fadeIn(duration: 400.ms);
  }

  Widget _buildAppCard(String lang) {
    return GlassCard(
      padding: const EdgeInsets.all(24),
      borderRadius: 24,
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppColors.primaryGradient,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.accent.withOpacity(0.4),
                      blurRadius: 20,
                    ),
                  ],
                ),
                child: const Icon(Icons.remove_red_eye_rounded,
                    color: Colors.white, size: 30),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ShaderMask(
                    shaderCallback: (b) =>
                        AppColors.primaryGradient.createShader(b),
                    child: const Text(
                      'BVision',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    AppStrings.get('version', lang),
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Divider(color: AppColors.border, height: 1),
          const SizedBox(height: 20),
          Text(
            AppStrings.get('about_desc', lang),
            style: const TextStyle(
              fontSize: 15,
              color: AppColors.textSecondary,
              height: 1.6,
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: 150.ms).slideY(begin: 0.2);
  }

  Widget _buildFeatureSection(String lang) {
    final features = [
      _AboutFeature(
        icon: Icons.accessibility_new_rounded,
        title: AppStrings.get('accessibility', lang),
        description: AppStrings.get('accessibility_desc', lang),
        gradient: const LinearGradient(
          colors: [Color(0xFF3B7EFF), Color(0xFF7B5AFF)],
        ),
      ),
      _AboutFeature(
        icon: Icons.wifi_off_rounded,
        title: AppStrings.get('offline', lang),
        description: AppStrings.get('offline_desc', lang),
        gradient: const LinearGradient(
          colors: [Color(0xFFFF9F00), Color(0xFFFF6B00)],
        ),
      ),
      _AboutFeature(
        icon: Icons.lock_outline_rounded,
        title: AppStrings.get('privacy', lang),
        description: AppStrings.get('privacy_desc', lang),
        gradient: const LinearGradient(
          colors: [Color(0xFF00C896), Color(0xFF00A878)],
        ),
      ),
      _AboutFeature(
        icon: Icons.record_voice_over_rounded,
        title: lang == 'ar'
            ? 'التغذية الصوتية'
            : lang == 'fr'
                ? 'Retour vocal'
                : 'Voice Feedback',
        description: lang == 'ar'
            ? 'اسمع النتيجة بصوت عالٍ فوراً'
            : lang == 'fr'
                ? 'Entendez le résultat instantanément'
                : 'Hear the result out loud instantly',
        gradient: const LinearGradient(
          colors: [Color(0xFFFF5C8A), Color(0xFFFF3D6E)],
        ),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          lang == 'ar'
              ? 'الميزات'
              : lang == 'fr'
                  ? 'Fonctionnalités'
                  : 'Features',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 14),
        ...features.asMap().entries.map(
              (e) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _FeatureRow(feature: e.value)
                    .animate()
                    .fadeIn(delay: Duration(milliseconds: 200 + e.key * 80))
                    .slideX(begin: 0.1),
              ),
            ),
      ],
    );
  }

  Widget _buildSupportedNotes(String lang) {
    // Match your actual labels.txt
    final notes = ['5DT', '10DT', '20DT', '50DT'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          lang == 'ar'
              ? 'الأوراق النقدية المدعومة'
              : lang == 'fr'
                  ? 'Billets supportés'
                  : 'Supported Banknotes',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 14),
        GlassCard(
          padding: const EdgeInsets.all(20),
          borderRadius: 20,
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: notes
                .map(
                  (n) => Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: AppColors.primaryGradient,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.accent.withOpacity(0.25),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Text(
                      n,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ).animate().fadeIn(delay: 500.ms).slideY(begin: 0.2),
      ],
    );
  }

  Widget _buildLanguageSwitch(BuildContext context, String lang) {
    return GlassCard(
      padding: const EdgeInsets.all(20),
      borderRadius: 20,
      onTap: () {
        // Announce language change
        final tts = context.read<TtsService>();
        tts.speakInLang(
          lang == 'ar'
              ? 'تغيير اللغة'
              : lang == 'fr'
                  ? 'Changer la langue'
                  : 'Change language',
          lang,
        );
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder: (_, __, ___) => const LanguageSelectionScreen(),
            transitionsBuilder: (_, anim, __, child) =>
                FadeTransition(opacity: anim, child: child),
            transitionDuration: const Duration(milliseconds: 400),
          ),
        );
      },
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppColors.primaryGradient,
            ),
            child: const Icon(Icons.language_rounded,
                color: Colors.white, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lang == 'ar'
                      ? 'تغيير اللغة'
                      : lang == 'fr'
                          ? 'Changer la langue'
                          : 'Change Language',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  lang == 'en'
                      ? 'English'
                      : lang == 'fr'
                          ? 'Français'
                          : 'العربية',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
        ],
      ),
    ).animate().fadeIn(delay: 600.ms).slideY(begin: 0.2);
  }

  Widget _buildFooter(String lang) {
    return Center(
      child: Column(
        children: [
          Text(
            lang == 'ar'
                ? 'صُنع بـ ❤️ للمكفوفين'
                : lang == 'fr'
                    ? 'Fait avec ❤️ pour les malvoyants'
                    : 'Made with ❤️ for the visually impaired',
            style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            AppStrings.get('version', lang),
            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
        ],
      ),
    ).animate().fadeIn(delay: 700.ms);
  }
}

class _AboutFeature {
  final IconData icon;
  final String title;
  final String description;
  final Gradient gradient;
  const _AboutFeature({
    required this.icon,
    required this.title,
    required this.description,
    required this.gradient,
  });
}

class _FeatureRow extends StatelessWidget {
  final _AboutFeature feature;
  const _FeatureRow({required this.feature});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: AppColors.surfaceLight,
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: feature.gradient,
            ),
            child: Icon(feature.icon, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  feature.title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  feature.description,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}