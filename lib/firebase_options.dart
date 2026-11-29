// Firebase settings for the "rockyrunwafel" project (Google sign-in,
// cloud best score, leaderboard). Same format `flutterfire configure` writes;
// re-running that command may replace this file.
//
// These values identify the project; they are not secrets. Access is
// controlled by the Firestore rules (firestore.rules) and Firebase Auth.

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
            'Cloud save is only set up for Android and the web.');
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDBGtCLvEtLBkm3VnvfbWLKU0fHWFo0TWI',
    appId: '1:923308754868:web:9b45d63b2b7dcfe51714e1',
    messagingSenderId: '923308754868',
    projectId: 'rockyrunwafel',
    // Sign-in runs through the game's own domain (Vercel forwards /__/auth to
    // Firebase, see web/vercel.json). Safari and new Chrome block sign-in on a
    // different domain.
    authDomain: 'rockyrunwafel.vercel.app',
    storageBucket: 'rockyrunwafel.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBTGgNsqb_jXBinxxD3boIrgftkgMxLyOU',
    appId: '1:923308754868:android:34753224c97dae031714e1',
    messagingSenderId: '923308754868',
    projectId: 'rockyrunwafel',
    storageBucket: 'rockyrunwafel.firebasestorage.app',
  );
}
