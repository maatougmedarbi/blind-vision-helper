import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../services/camera_service.dart';
import '../services/classifier_service.dart';
import '../services/history_service.dart';
import '../services/language_service.dart';
import '../services/tts_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_strings.dart';
import 'result_screen.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver {
  late CameraService _cameraService;
  late ClassifierService _classifier;
  bool _capturing = false;
  bool _isProcessing = false;
  bool _initialized = false;
  bool _navigating = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _cameraService = CameraService();
    _classifier = ClassifierService();
    _initAll();
  }

  Future<void> _initAll() async {
    await _cameraService.initialize();
    await _classifier.initialize();
    if (mounted) {
      setState(() => _initialized = true);
      _startDetectionLoop();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final ctrl = _cameraService.controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      _cameraService.disposeCamera();
    } else if (state == AppLifecycleState.resumed) {
      _cameraService.initialize();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _navigating = true; // stops the detection loop
    _cameraService.disposeCamera();
    _classifier.dispose();
    super.dispose();
  }

  void _startDetectionLoop() {
    Future.doWhile(() async {
      if (_navigating || !mounted) return false;

      if (!_capturing && _initialized) {
        _capturing = true;
        try {
          final file = await _cameraService.capture();
          if (file == null) {
            _capturing = false;
            await Future.delayed(const Duration(milliseconds: 500));
            return !_navigating && mounted;
          }

          final bytes = await file.readAsBytes();
          if (mounted) setState(() => _isProcessing = true);
          final detections = await _classifier.detect(bytes);
          if (mounted) setState(() => _isProcessing = false);

          if (!mounted || _navigating) return false;

          if (detections.isNotEmpty) {
            detections.sort((a, b) => b.confidence.compareTo(a.confidence));
            final result = detections.first;
            _navigating = true;
            _capturing = false;
            await _onDetected(result, file.path);
            return false; // stop loop
          }
        } catch (_) {
          // skip bad frame, keep looping
        } finally {
          _capturing = false;
        }
      }

      // Short yield so the UI can update between frames
      await Future.delayed(const Duration(milliseconds: 100));
      return !_navigating && mounted;
    });
  }

  Future<void> _onDetected(Detection result, String imagePath) async {
    HapticFeedback.heavyImpact();

    final lang = context.read<LanguageService>().language;
    final tts = context.read<TtsService>();
    final historyService = context.read<HistoryService>();

    await historyService.addRecord(
      ScanRecord(
        denomination: result.label,
        timestamp: DateTime.now(),
        imagePath: imagePath,
      ),
    );

    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => ResultScreen(
          denomination: result.label,
          confidence: result.confidence,
          imagePath: imagePath,
        ),
        transitionsBuilder: (_, anim, __, child) => FadeTransition(
          opacity: anim,
          child: child,
        ),
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );

    final spokenText = AppStrings.speakResult(result.label, lang);
    await tts.speak(spokenText);
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageService>().language;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          _buildPreview(),
          const _ScanLineOverlay(),
          _buildTopBar(lang),
          _buildBottomHint(lang),
          if (_isProcessing) _buildProcessingOverlay(lang),
        ],
      ),
    );
  }

  Widget _buildPreview() {
    if (!_initialized || _cameraService.controller == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.accent),
      );
    }
    final ctrl = _cameraService.controller!;
    if (!ctrl.value.isInitialized) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.accent),
      );
    }
    return CameraPreview(ctrl);
  }

  Widget _buildTopBar(String lang) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(
            children: [
              _CircleButton(
                icon: Icons.arrow_back_ios_new_rounded,
                onTap: () {
                  _navigating = true;
                  Navigator.of(context).pop();
                },
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black45,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white24),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.success,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      AppStrings.get('scan_banknote', lang),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              const SizedBox(width: 44),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomHint(String lang) {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [
              Colors.black.withOpacity(0.85),
              Colors.transparent,
            ],
          ),
        ),
        padding: const EdgeInsets.only(bottom: 48, top: 40),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const _PulsingDot(),
              const SizedBox(height: 14),
              Text(
                AppStrings.get('align_banknote', lang),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  shadows: [Shadow(color: Colors.black54, blurRadius: 8)],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                AppStrings.get('processing', lang),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.5),
                  fontSize: 13,
                ),
              )
                  .animate(onPlay: (c) => c.repeat(reverse: true))
                  .fadeIn(duration: 900.ms)
                  .then()
                  .fadeOut(duration: 900.ms),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProcessingOverlay(String lang) {
    return Container(
      color: Colors.black.withOpacity(0.65),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(
              color: AppColors.accent,
              strokeWidth: 3,
            ),
            const SizedBox(height: 20),
            Text(
              AppStrings.get('processing', lang),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 200.ms);
  }
}

// ─── reused unchanged ──────────────────────────────────────────────────────────

class _CircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _CircleButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.black45,
          border: Border.all(color: Colors.white24),
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }
}

// ─── Sweeping scan line (full screen) ─────────────────────────────────────────

class _ScanLineOverlay extends StatefulWidget {
  const _ScanLineOverlay();

  @override
  State<_ScanLineOverlay> createState() => _ScanLineOverlayState();
}

class _ScanLineOverlayState extends State<_ScanLineOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _anim,
        builder: (_, __) => CustomPaint(
          size: Size.infinite,
          painter: _ScanPainter(_anim.value),
        ),
      ),
    );
  }
}

class _ScanPainter extends CustomPainter {
  final double progress;
  _ScanPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height * progress;

    final linePaint = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.transparent,
          AppColors.accent.withOpacity(0.9),
          AppColors.accentPurple.withOpacity(0.9),
          Colors.transparent,
        ],
        stops: const [0.0, 0.35, 0.65, 1.0],
      ).createShader(Rect.fromLTWH(0, y - 1, size.width, 2))
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);

    final glowPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppColors.accent.withOpacity(0.12),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, y, size.width, 50));
    canvas.drawRect(Rect.fromLTWH(0, y, size.width, 50), glowPaint);
  }

  @override
  bool shouldRepaint(_ScanPainter old) => old.progress != progress;
}

// ─── Pulsing dot ──────────────────────────────────────────────────────────────

class _PulsingDot extends StatefulWidget {
  const _PulsingDot();

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _scale = Tween<double>(begin: 0.8, end: 1.3).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.accent,
          boxShadow: [
            BoxShadow(
              color: AppColors.accent.withOpacity(0.6),
              blurRadius: 10,
              spreadRadius: 2,
            ),
          ],
        ),
      ),
    );
  }
}