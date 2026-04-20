import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
///
/// Example:
/// ```dart
/// import 'firebase_options.dart';
/// // ...
/// await Firebase.initializeApp(
///   options: DefaultFirebaseOptions.currentPlatform,
/// );
/// ```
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
          'DefaultFirebaseOptions have not been configured for linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyCFkxOlbtuNZ_t-hya9uUK09so2v-dHp3U',
    appId: '1:802516554269:web:7ce0ea1b9b4d3b01e86cf4',
    messagingSenderId: '802516554269',
    projectId: 'smartguard-99d5a',
    authDomain: 'smartguard-99d5a.firebaseapp.com',
    storageBucket: 'smartguard-99d5a.firebasestorage.app',
    databaseURL: 'https://smartguard-99d5a-default-rtdb.asia-southeast1.firebasedatabase.app',
    measurementId: 'G-9HQ3DFRQ8Y',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCh2B6vdW6KFbEi1WQ_Z1UlJFo3uTaywx8',
    appId: '1:802516554269:android:5415140a1084f39ae86cf4',
    messagingSenderId: '802516554269',
    projectId: 'smartguard-99d5a',
    databaseURL: 'https://smartguard-99d5a-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'smartguard-99d5a.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyCbbd8yVfaQCwmRRJcswH0zx0l-diVO04I',
    appId: '1:802516554269:ios:afbc461e641ec911e86cf4',
    messagingSenderId: '802516554269',
    projectId: 'smartguard-99d5a',
    databaseURL: 'https://smartguard-99d5a-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'smartguard-99d5a.firebasestorage.app',
    iosBundleId: 'com.smartguard.smartguard',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyCbbd8yVfaQCwmRRJcswH0zx0l-diVO04I',
    appId: '1:802516554269:ios:afbc461e641ec911e86cf4',
    messagingSenderId: '802516554269',
    projectId: 'smartguard-99d5a',
    databaseURL: 'https://smartguard-99d5a-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'smartguard-99d5a.firebasestorage.app',
    iosBundleId: 'com.smartguard.smartguard',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyCFkxOlbtuNZ_t-hya9uUK09so2v-dHp3U',
    appId: '1:802516554269:web:badfc3d77b23c6abe86cf4',
    messagingSenderId: '802516554269',
    projectId: 'smartguard-99d5a',
    authDomain: 'smartguard-99d5a.firebaseapp.com',
    storageBucket: 'smartguard-99d5a.firebasestorage.app',
    databaseURL: 'https://smartguard-99d5a-default-rtdb.firebaseio.com',
    measurementId: 'G-NFLWH9XN1F',
  );

}