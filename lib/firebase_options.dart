// File generated manually based on Firebase Console config
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    throw UnsupportedError(
      'DefaultFirebaseOptions have not been configured for this platform.',
    );
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyA_4S2E8u_vNcZ0wGUAMef6b-XAGfz6Q2s',
    authDomain: 'travel-parcel-app.firebaseapp.com',
    projectId: 'travel-parcel-app',
    storageBucket: 'travel-parcel-app.firebasestorage.app',
    messagingSenderId: '431839094086',
    appId: '1:431839094086:web:ce1653a755355ababc7147',
    measurementId: 'G-1T7M4VGN6H',
  );
}