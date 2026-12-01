// lib/firebase_options.dart
// Auto-generated from google-services.json
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        return android;
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCU9bynVle137CvXKuU-I5EzLdFklllQoU',
    appId: '1:392266835999:android:a62fabca3cf3f887b00d2a',
    messagingSenderId: '392266835999',
    projectId: 'kreditapp-u1qtms',
    storageBucket: 'kreditapp-u1qtms.firebasestorage.app',
  );

  // Web — get this from Firebase Console → Project Settings → Web app → Config
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyCU9bynVle137CvXKuU-I5EzLdFklllQoU',
    appId: '1:392266835999:web:64bb724ab75f8d08b00d2a',
    messagingSenderId: '392266835999',
    projectId: 'kreditapp-u1qtms',
    storageBucket: 'kreditapp-u1qtms.firebasestorage.app',
    authDomain: 'kreditapp-u1qtms.firebaseapp.com',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyCU9bynVle137CvXKuU-I5EzLdFklllQoU',
    appId: '1:392266835999:ios:0000000000000000b00d2a',
    messagingSenderId: '392266835999',
    projectId: 'kreditapp-u1qtms',
    storageBucket: 'kreditapp-u1qtms.firebasestorage.app',
    iosBundleId: 'com.mycompany.kreditapp',
  );
}
