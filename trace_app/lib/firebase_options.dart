import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyC2GNPNbdW7SBjHQhot76YXmQ5nPTi3q1c',
    appId: '1:604756208107:android:13493b75292863eab7d1ae',
    messagingSenderId: '604756208107',
    projectId: 'ghost-net-tracker',
    storageBucket: 'ghost-net-tracker.firebasestorage.app',
    databaseURL: 'https://ghost-net-tracker-default-rtdb.firebaseio.com',
  );

  static const FirebaseOptions currentPlatform = android;
}
