import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

class CameraService extends ChangeNotifier {
  CameraController? _controller;
  List<CameraDescription> _cameras = [];
  bool _isInitialized = false;
  bool _isCapturing = false;
  String? _error;

  CameraController? get controller => _controller;
  bool get isInitialized => _isInitialized;
  bool get isCapturing => _isCapturing;
  String? get error => _error;

  Future<void> initialize() async {
    if (_isInitialized) return;
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        _error = 'No cameras available';
        notifyListeners();
        return;
      }
      _controller = CameraController(
        _cameras.first,
        ResolutionPreset.medium, // 640×480-ish — enough for 640px model input
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      await _controller!.initialize();

      // ── Speed optimisations ────────────────────────────────────────────────
      // Flash OFF: prevents the camera from entering the AE precapture
      // sequence (STATE_WAITING_PRECAPTURE_DONE) that gets stuck for 2-3s
      // when the camera thinks flash is required (aeState=5).
      await _controller!.setFlashMode(FlashMode.off);

      // Lock focus & exposure to continuous — avoids a full AF trigger
      // on every takePicture() call.
      await _controller!.setFocusMode(FocusMode.auto);
      await _controller!.setExposureMode(ExposureMode.auto);
      // ──────────────────────────────────────────────────────────────────────

      _isInitialized = true;
      _error = null;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isInitialized = false;
      notifyListeners();
    }
  }

  Future<XFile?> capture() async {
    if (!_isInitialized || _controller == null || _isCapturing) return null;
    try {
      _isCapturing = true;
      notifyListeners();
      final file = await _controller!.takePicture();
      _isCapturing = false;
      notifyListeners();
      return file;
    } catch (e) {
      _isCapturing = false;
      _error = e.toString();
      notifyListeners();
      return null;
    }
  }

  Future<void> disposeCamera() async {
    if (_controller != null) {
      await _controller!.dispose();
      _controller = null;
      _isInitialized = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }
}