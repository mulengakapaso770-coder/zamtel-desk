// Firebase configuration for project "zamteldesk" (Android app
// zm.zamtel.zamteldesk). Generated from `firebase apps:sdkconfig ANDROID`.
// These values identify the project; they are not secrets. Access control is
// enforced by firestore.rules.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
            'ZamtelDesk is configured for Android only. Register another '
            'platform in Firebase to run it elsewhere.');
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCOV8wKK2L6p7RgzZgYIDI121O5gDRu-rk',
    appId: '1:888615593351:android:4edd81572fea86b3099f22',
    messagingSenderId: '888615593351',
    projectId: 'zamteldesk',
    storageBucket: 'zamteldesk.firebasestorage.app',
  );
}
