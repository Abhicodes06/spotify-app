// Replace this file's values by running `dart pub global activate flutterfire_cli`
// then `flutterfire configure` from the project root (it regenerates firebase_options.dart).
//
// Until then, paste your app's keys from Firebase Console → Project settings → Your apps.

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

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
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyD-xKaiE5JoDt_lfBi11ZIyrFYrHCpICDo',
    appId: '1:1091344534638:web:eac9bd247da01154c46a7f',
    messagingSenderId: '1091344534638',
    projectId: 'abhidemoapplication-253f16a5',
    authDomain: 'abhidemoapplication-253f16a5.firebaseapp.com',
    storageBucket: 'abhidemoapplication-253f16a5.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyC-NkDKwjQE-uEZ-amSN7muneMp54qlorM',
    appId: '1:1091344534638:android:b762801055da2c85c46a7f',
    messagingSenderId: '1091344534638',
    projectId: 'abhidemoapplication-253f16a5',
    storageBucket: 'abhidemoapplication-253f16a5.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyD-2mMl23uRxUXfUNlG849nncDE_FHUiIE',
    appId: '1:1091344534638:ios:059f99a146f1b5a9c46a7f',
    messagingSenderId: '1091344534638',
    projectId: 'abhidemoapplication-253f16a5',
    storageBucket: 'abhidemoapplication-253f16a5.firebasestorage.app',
    androidClientId: '1091344534638-vji5tctrpa90fa2ribpl7i7qfej0e9fv.apps.googleusercontent.com',
    iosClientId: '1091344534638-8o3fcfpqcdp3kqp8ssiomgccg69mtsqv.apps.googleusercontent.com',
    iosBundleId: 'com.example.spotifyApp',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyD-2mMl23uRxUXfUNlG849nncDE_FHUiIE',
    appId: '1:1091344534638:ios:059f99a146f1b5a9c46a7f',
    messagingSenderId: '1091344534638',
    projectId: 'abhidemoapplication-253f16a5',
    storageBucket: 'abhidemoapplication-253f16a5.firebasestorage.app',
    androidClientId: '1091344534638-vji5tctrpa90fa2ribpl7i7qfej0e9fv.apps.googleusercontent.com',
    iosClientId: '1091344534638-8o3fcfpqcdp3kqp8ssiomgccg69mtsqv.apps.googleusercontent.com',
    iosBundleId: 'com.example.spotifyApp',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyD-xKaiE5JoDt_lfBi11ZIyrFYrHCpICDo',
    appId: '1:1091344534638:web:905d75829bb40945c46a7f',
    messagingSenderId: '1091344534638',
    projectId: 'abhidemoapplication-253f16a5',
    authDomain: 'abhidemoapplication-253f16a5.firebaseapp.com',
    storageBucket: 'abhidemoapplication-253f16a5.firebasestorage.app',
  );

}