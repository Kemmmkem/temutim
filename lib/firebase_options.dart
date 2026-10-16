// Android configuration derived from the project's downloaded google-services.json.
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return android;
    }
    throw UnsupportedError(
      'Firebase TemuTim baru dikonfigurasi untuk Android.',
    );
  }

  static const android = FirebaseOptions(
    apiKey: "AIzaSyCO0fRccuaJQ-cNwv2bCzWP5T9NMap0AIg",
    appId: "1:980139191094:android:3f7c5620cac678d9a32197",
    messagingSenderId: "980139191094",
    projectId: "temutim-5b2f5",
    storageBucket: "temutim-5b2f5.firebasestorage.app",
  );
}
