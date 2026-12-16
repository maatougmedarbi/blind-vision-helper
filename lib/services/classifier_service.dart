import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:image/image.dart' as img;

class Detection {
  final RectData box;
  final String label;
  final double confidence;
  Detection(this.box, this.label, this.confidence);
}

/// Bounding box in XYXY format (pixel coords relative to inputSize=640)
class RectData {
  final double x1, y1, x2, y2;
  RectData(this.x1, this.y1, this.x2, this.y2);
}

class ClassifierService {
  Interpreter? _interpreter;
  List<String> _labels = [];
  bool _disposed = false;

  static const int _inputSize = 640;
  static const double _confThreshold = 0.4;

  // YOLO26 TFLite end-to-end output.
  // Layout A (normal):     [1, max_det, 6]  — each row is one detection
  // Layout B (transposed): [1, 6, max_det]  — each column is one detection
  // Both layouts carry: [x1, y1, x2, y2, confidence, class_id]
  late int _maxDet;
  bool _isTransposed = false;

  // Pre-allocated buffers — reused every frame to avoid GC pressure
  late Float32List _inputBuffer;                   // flat [640*640*3]
  late List<List<List<double>>> _outputNormal;     // [1][max_det][6]
  late List<List<List<double>>> _outputTransposed; // [1][6][max_det]

  Future<void> initialize() async {
    // Use up to 4 threads for TFLite inference
    final options = InterpreterOptions()..threads = 4;
    _interpreter = await Interpreter.fromAsset(
      'assets/models/model.tflite',
      options: options,
    );

    final inShape  = _interpreter!.getInputTensor(0).shape;
    final outShape = _interpreter!.getOutputTensor(0).shape;
    print('INPUT  SHAPE: $inShape');
    print('OUTPUT SHAPE: $outShape');

    // Detect layout: if dim-1 == 6 the tensor is transposed.
    // Normal:     [1, 300, 6]  → outShape[1]=300, outShape[2]=6
    // Transposed: [1, 6, 300]  → outShape[1]=6,   outShape[2]=300
    if (outShape.length >= 3 && outShape[1] == 6 && outShape[2] > 6) {
      _isTransposed = true;
      _maxDet = outShape[2];
    } else {
      _isTransposed = false;
      _maxDet = outShape[1];
    }
    print('max_det: $_maxDet  |  transposed: $_isTransposed');

    // Pre-allocate ALL buffers once at init — never allocate inside detect()
    _inputBuffer = Float32List(_inputSize * _inputSize * 3);
    _outputNormal = List.generate(
        1, (_) => List.generate(_maxDet, (_) => List.filled(6, 0.0)));
    _outputTransposed = List.generate(
        1, (_) => List.generate(6, (_) => List.filled(_maxDet, 0.0)));

    final data = await rootBundle.loadString('assets/models/labels.txt');
    _labels = data.split('\n').where((l) => l.trim().isNotEmpty).toList();
    print('LABELS (${_labels.length}): $_labels');
  }

  Future<List<Detection>> detect(Uint8List jpegBytes) async {
    // Guard: interpreter may have been disposed while we were waiting
    if (_interpreter == null || _disposed) return [];

    img.Image? image = img.decodeImage(jpegBytes);
    if (image == null) return [];

    image = img.copyResize(
      image,
      width: _inputSize,
      height: _inputSize,
      interpolation: img.Interpolation.linear,
    );

    // Fast bulk copy: getBytes() returns raw RGB uint8 in one call —
    // avoids 409,600 individual getPixel() Dart calls
    final Uint8List raw = image.getBytes(order: img.ChannelOrder.rgb);
    for (int i = 0; i < raw.length; i++) {
      _inputBuffer[i] = raw[i] / 255.0;
    }
    final input = _inputBuffer.reshape([1, _inputSize, _inputSize, 3]);

    // Guard again: user may have navigated back during decode/resize above
    if (_interpreter == null || _disposed) return [];

    // Clear the reusable output buffer (fillRange is faster than List.generate)
    final List<List<List<double>>> outputBuffer;
    if (_isTransposed) {
      for (final field in _outputTransposed[0]) {
        field.fillRange(0, _maxDet, 0.0);
      }
      outputBuffer = _outputTransposed;
    } else {
      for (final det in _outputNormal[0]) {
        det.fillRange(0, 6, 0.0);
      }
      outputBuffer = _outputNormal;
    }

    _interpreter!.run(input, outputBuffer);

    // Parse results with direct typed indexing (no closures, no dynamic casts)
    final List<Detection> results = [];
    final inner = outputBuffer[0];

    if (_isTransposed) {
      // inner[fieldIdx][detIdx]
      final confList  = inner[4];
      final classList = inner[5];
      final x1List    = inner[0];
      final y1List    = inner[1];
      final x2List    = inner[2];
      final y2List    = inner[3];
      for (int i = 0; i < _maxDet; i++) {
        final confidence = confList[i];
        if (confidence < _confThreshold) continue;
        final classId = classList[i].toInt();
        if (classId < 0 || classId >= _labels.length) continue;
        results.add(Detection(
          RectData(x1List[i], y1List[i], x2List[i], y2List[i]),
          _labels[classId],
          confidence,
        ));
      }
    } else {
      // inner[detIdx][fieldIdx]
      for (int i = 0; i < _maxDet; i++) {
        final det = inner[i];
        final confidence = det[4];
        if (confidence < _confThreshold) continue;
        final classId = det[5].toInt();
        if (classId < 0 || classId >= _labels.length) continue;
        results.add(Detection(
          RectData(det[0], det[1], det[2], det[3]),
          _labels[classId],
          confidence,
        ));
      }
    }

    results.sort((a, b) => b.confidence.compareTo(a.confidence));
    return results;
  }

  void dispose() {
    _disposed = true;
    _interpreter?.close();
    _interpreter = null;
  }
}