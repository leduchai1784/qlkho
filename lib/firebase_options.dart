import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    return android;
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: "AIzaSyDr_5F4tjdBAbRQGCnuOcrrP3vNd-hAKbk",
    authDomain: "qlkho-warehouse.firebaseapp.com",
    projectId: "qlkho-warehouse",
    storageBucket: "qlkho-warehouse.firebasestorage.app",
    messagingSenderId: "1049726426975",
    appId: "1:1049726426975:web:c4e491307e18067827a0ea",
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: "AIzaSyDr_5F4tjdBAbRQGCnuOcrrP3vNd-hAKbk",
    appId: "1:1049726426975:web:c4e491307e18067827a0ea",
    messagingSenderId: "1049726426975",
    projectId: "qlkho-warehouse",
    storageBucket: "qlkho-warehouse.firebasestorage.app",
  );
}