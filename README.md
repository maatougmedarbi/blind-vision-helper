# BVision

BVision is a Flutter mobile app that helps blind and visually impaired people recognize Tunisian dinar banknotes. You point the phone camera at a note, the app detects it on the device and reads the value out loud.

Everything runs offline. The detection model ships inside the app, so no image ever leaves the phone.

## Features

- Detects 5, 10, 20 and 50 dinar notes from the live camera feed
- Speaks the result using the phone's text-to-speech engine
- English, French and Arabic, with right-to-left layout for Arabic
- Can be used without looking at the screen: the volume buttons move between tabs and actions, and every step is announced by voice
- Vibration feedback when a note is detected
- Keeps a history of the last 50 scans
- Works fully offline, no account and no data collection

## How it works

The camera screen grabs frames in a loop and passes them to a YOLO object detection model converted to TensorFlow Lite (`assets/models/model.tflite`). Each frame is resized to 640x640, normalized and run through the interpreter. Detections under 40% confidence are dropped, and the most confident one is shown on the result screen and spoken in the selected language.

The model output can come in two layouts (`[1, N, 6]` or `[1, 6, N]`), and the classifier checks the tensor shape at startup to handle both.

Volume button presses are captured natively in `MainActivity.kt` and sent to Flutter through an `EventChannel`:

- Volume up: move to the next tab or option
- Volume down: open the selected tab or confirm the action

## Project structure

```
lib/
  main.dart                  app entry, providers and theme
  screens/                   language selection, home, camera, result, history, about
  services/
    camera_service.dart      camera setup and capture
    classifier_service.dart  TFLite model loading and inference
    tts_service.dart         text-to-speech per language
    language_service.dart    selected language, saved locally
    history_service.dart     scan history, saved locally
  utils/                     colors, translated strings
  widgets/                   shared UI components
assets/
  models/                    model.tflite and labels.txt
  fonts/                     Sora font
```

## Tech stack

- Flutter / Dart
- tflite_flutter for on-device inference
- camera, flutter_tts, vibration, permission_handler
- provider for state management
- shared_preferences for language and history

## Getting started

Requirements: Flutter SDK 3.x and an Android device running Android 8.0 (API 26) or newer. A real device is recommended since the app depends on the camera.

```
git clone https://github.com/maatougmedarbi/blind-vision-helper.git
cd blind-vision-helper
flutter pub get
flutter run
```

To build a release APK:

```
flutter build apk --release
```

On first launch the app asks for camera permission and for the language to use.

## Notes

- The model file is around 80 MB, so the first clone takes a little while.
- The volume button navigation is implemented on Android only.
- Detection quality depends on lighting. Holding the note flat and filling most of the frame gives the best results.
