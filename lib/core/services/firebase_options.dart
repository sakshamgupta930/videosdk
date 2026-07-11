// File: lib/core/services/firebase_options.dart
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  // Placeholder keys - replacement with actual user Firebase project config is recommended
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyMockKeyForWeb1234567890',
    appId: '1:1234567890:web:abcdef123456',
    messagingSenderId: '1234567890',
    projectId: 'connectnow-webrtc',
    authDomain: 'connectnow-webrtc.firebaseapp.com',
    storageBucket: 'connectnow-webrtc.appspot.com',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyMockKeyForAndroid123456789',
    appId: '1:1234567890:android:abcdef123456',
    messagingSenderId: '1234567890',
    projectId: 'connectnow-webrtc',
    storageBucket: 'connectnow-webrtc.appspot.com',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyMockKeyForIOS1234567890',
    appId: '1:1234567890:ios:abcdef123456',
    messagingSenderId: '1234567890',
    projectId: 'connectnow-webrtc',
    storageBucket: 'connectnow-webrtc.appspot.com',
    iosBundleId: 'com.connect.now',
  );
}
