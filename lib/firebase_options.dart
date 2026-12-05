// File generated for the "Enervara" Firebase project (health-81575).
//
// ⚠️  PLACEHOLDER — apiKey/appId values below are NOT real yet. See
// FIREBASE_SETUP.md at the repo root of mobile_app/ for exactly how to fill
// them in (two options: paste config from the Firebase console, or run
// `flutterfire configure` yourself, which overwrites this file with the
// real thing in the same shape).
//
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
///
/// Usage:
/// ```dart
/// import 'firebase_options.dart';
/// // ...
/// await Firebase.initializeApp(
///   options: DefaultFirebaseOptions.currentPlatform,
/// );
/// ```
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for macos - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      case TargetPlatform.windows:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for windows - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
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

  // ── Web ── (Firebase console → Project settings → General → Your apps →
  // Web app → the `firebaseConfig` object shown there maps 1:1 to these fields)

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyB-QQP09YDZn77lEoPkG0eRqYwpH_WqNsY',
    appId: '1:832377947105:web:ef495d5f75d7c49b0208a0',
    messagingSenderId: '832377947105',
    projectId: 'bustling-icon-484916-e1',
    authDomain: 'bustling-icon-484916-e1.firebaseapp.com',
    storageBucket: 'bustling-icon-484916-e1.firebasestorage.app',
    measurementId: 'G-YCF9BKQT5K',
  );
  // ── Android ── (from google-services.json, once added at
  // android/app/google-services.json — see FIREBASE_SETUP.md)

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyD_ezPYRRQvBa03PjlV_I4-264iz0czV4M',
    appId: '1:832377947105:android:bcdcbcffa44c0c3a0208a0',
    messagingSenderId: '832377947105',
    projectId: 'bustling-icon-484916-e1',
    storageBucket: 'bustling-icon-484916-e1.firebasestorage.app',
  );
  // ── iOS ── (from GoogleService-Info.plist, once added at
  // ios/Runner/GoogleService-Info.plist — see FIREBASE_SETUP.md)

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyCySGUFfSOP2lOJbAM4S5gt9EoJtgJReAQ',
    appId: '1:832377947105:ios:c84524eff3b94a540208a0',
    messagingSenderId: '832377947105',
    projectId: 'bustling-icon-484916-e1',
    storageBucket: 'bustling-icon-484916-e1.firebasestorage.app',
    iosBundleId: 'com.enervara.app',
  );
}
