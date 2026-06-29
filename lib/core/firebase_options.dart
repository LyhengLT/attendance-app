// PLACEHOLDER — generated file.
//
// Replace this file by running:
//   dart pub global activate flutterfire_cli
//   flutterfire configure
//
// That command creates a real firebase_options.dart with your project keys
// and also drops android/app/google-services.json + ios/Runner/
// GoogleService-Info.plist. The values below are dummies so the project
// compiles; social login will not work until you run flutterfire configure.

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform, kIsWeb;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return _stub;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
      case TargetPlatform.iOS:
        return _stub;
      default:
        return _stub;
    }
  }

  static const FirebaseOptions _stub = FirebaseOptions(
    apiKey: 'REPLACE_ME',
    appId: 'REPLACE_ME',
    messagingSenderId: 'REPLACE_ME',
    projectId: 'REPLACE_ME',
  );
}
