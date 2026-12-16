import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../services/language_service.dart';
import '../services/tts_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_strings.dart';
import 'home_screen.dart';
import 'history_screen.dart';
import 'about_screen.dart';

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => MainShellScreenState();
}

class MainShellScreenState extends State<MainShellScreen> {
  int _currentIndex = 0;
  int _srFocus = 0; // which bottom tab is focused

  // 0 = navigating tabs, 1 = navigating inside current screen
  bool _insideScreen = false;

  // Each screen exposes its own up/down/enter handlers via these callbacks
  VoidCallback? _onScreenUp;
  VoidCallback? _onScreenDown;
  VoidCallback? _onScreenEnter; // called when the screen is entered via Volume Down

  static const _volumeChannel =
      EventChannel('com.example.blind_vision_helper/volume');

  DateTime _lastKeyEvent = DateTime.fromMillisecondsSinceEpoch(0);
  static const _debounce = Duration(milliseconds: 500);

  @override
  void initState() {
    super.initState();
    // Single global listener — no other screen should listen to this channel
    _volumeChannel.receiveBroadcastStream().listen(_handleVolume);
    WidgetsBinding.instance.addPostFrameCallback((_) => _speakWelcome());
  }

  bool _shouldHandle() {
    final now = DateTime.now();
    if (now.difference(_lastKeyEvent) < _debounce) return false;
    _lastKeyEvent = now;
    return true;
  }

  void _handleVolume(dynamic event) {
    if (!_shouldHandle()) return;
    if (event == 'up') _onVolumeUp();
    if (event == 'down') _onVolumeDown();
  }

  /// Volume UP:
  /// - If inside a screen that has an up handler → delegate to it
  /// - If inside a screen with NO up handler → exit back to nav bar
  /// - If on nav bar → cycle to next tab
  Future<void> _onVolumeUp() async {
    final lang = context.read<LanguageService>().language;
    final tts = context.read<TtsService>();

    if (_insideScreen) {
      if (_onScreenUp != null) {
        _onScreenUp!();
        return;
      }
      // Screen has no up-handler (About, History) → exit back to nav bar
      setState(() => _insideScreen = false);
      HapticFeedback.selectionClick();
      final exitLabels = [
        AppStrings.get('sr_nav_home', lang),
        AppStrings.get('sr_nav_history', lang),
        AppStrings.get('sr_nav_about', lang),
      ];
      await tts.speak(exitLabels[_srFocus]);
      return;
    }

    // Navigate tabs
    final next = (_srFocus + 1) % 3;
    setState(() => _srFocus = next);
    HapticFeedback.selectionClick();
    final labels = [
      AppStrings.get('sr_nav_home', lang),
      AppStrings.get('sr_nav_history', lang),
      AppStrings.get('sr_nav_about', lang),
    ];
    await tts.speak(labels[next]);
  }

  /// Volume DOWN:
  /// - If on nav bar → activate focused tab (go into screen)
  /// - If inside screen → delegate to screen's down handler, or exit to nav
  Future<void> _onVolumeDown() async {
    final lang = context.read<LanguageService>().language;
    final tts = context.read<TtsService>();

    if (!_insideScreen) {
      // Activate tab and enter screen
      setState(() {
        _currentIndex = _srFocus;
        _insideScreen = true;
      });
      // Let the screen re-register its handlers (e.g. HomeScreen after a tab clear)
      _onScreenEnter?.call();
      HapticFeedback.mediumImpact();
      final screenLabels = [
        AppStrings.get('sr_home_screen', lang),
        AppStrings.get('sr_history_screen', lang),
        AppStrings.get('sr_about_screen', lang),
      ];
      await tts.speak(screenLabels[_srFocus]);
    } else {
      // Delegate to screen or go back to nav
      if (_onScreenDown != null) {
        _onScreenDown!();
      } else {
        // No screen handler — go back to nav bar
        setState(() => _insideScreen = false);
        HapticFeedback.selectionClick();
        final exitLabels = [
          AppStrings.get('sr_nav_home', lang),
          AppStrings.get('sr_nav_history', lang),
          AppStrings.get('sr_nav_about', lang),
        ];
        await tts.speak(exitLabels[_srFocus]);
      }
    }
  }

  /// Called by child screens to register their key handlers.
  /// [onEnter] is called every time the user enters this screen via Volume Down,
  /// allowing the screen to re-register its up/down handlers after a tab switch clears them.
  void registerScreenHandlers({
    VoidCallback? onUp,
    VoidCallback? onDown,
    VoidCallback? onEnter,
  }) {
    _onScreenUp = onUp;
    _onScreenDown = onDown;
    _onScreenEnter = onEnter;
  }

  void _switchTab(int index) {
    setState(() {
      _currentIndex = index;
      _srFocus = index;
      _insideScreen = false;
    });
    // Clear stale screen handlers from whatever screen was previously active.
    // The correct screen will re-register its handlers when entered via Volume Down.
    _onScreenUp = null;
    _onScreenDown = null;
    _onScreenEnter = null;
  }

  Future<void> _speakWelcome() async {
    final lang = context.read<LanguageService>().language;
    final tts = context.read<TtsService>();
    await tts.setLanguage(lang);
    await Future.delayed(const Duration(milliseconds: 600));
    await tts.speak(AppStrings.get('sr_welcome', lang));
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageService>().language;
    return Directionality(
      textDirection: lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: IndexedStack(
          index: _currentIndex,
          children: [
            HomeScreen(shellState: this),
            HistoryScreen(),
            AboutScreen(),
          ],
        ),
        bottomNavigationBar: _buildBottomNav(lang),
      ),
    );
  }

  Widget _buildBottomNav(String lang) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: const Border(top: BorderSide(color: AppColors.border, width: 1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavItem(
                icon: Icons.home_rounded,
                label: AppStrings.get('home', lang),
                isSelected: _currentIndex == 0,
                isFocused: _srFocus == 0 && !_insideScreen,
                onTap: () => _switchTab(0),
              ),
              _NavItem(
                icon: Icons.history_rounded,
                label: AppStrings.get('history', lang),
                isSelected: _currentIndex == 1,
                isFocused: _srFocus == 1 && !_insideScreen,
                onTap: () => _switchTab(1),
              ),
              _NavItem(
                icon: Icons.info_outline_rounded,
                label: AppStrings.get('about', lang),
                isSelected: _currentIndex == 2,
                isFocused: _srFocus == 2 && !_insideScreen,
                onTap: () => _switchTab(2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final bool isFocused;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.isFocused,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final showFocusRing = isFocused && !isSelected;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: isSelected ? AppColors.primaryGradient : null,
          border: showFocusRing
              ? Border.all(color: AppColors.accent, width: 2)
              : null,
          boxShadow: isSelected
              ? [BoxShadow(color: AppColors.accent.withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 4))]
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 26,
                color: isSelected ? Colors.white : isFocused ? AppColors.accent : AppColors.textMuted),
            const SizedBox(height: 4),
            Text(label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  color: isSelected ? Colors.white : isFocused ? AppColors.accent : AppColors.textMuted,
                )),
          ],
        ),
      ),
    );
  }
}