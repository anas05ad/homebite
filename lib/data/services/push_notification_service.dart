import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// Registers the device for Firebase Cloud Messaging and stores its token
/// on the user document, where the Cloud Functions read it to send order
/// updates. Only used when the Firebase backend is active.
class PushNotificationService {
  PushNotificationService(this._messaging, this._db);

  final FirebaseMessaging _messaging;
  final FirebaseFirestore _db;

  /// Called with (title, body) when a push arrives while the app is open.
  void Function(String title, String body)? onForegroundMessage;

  Future<void> init() async {
    try {
      await _messaging.requestPermission();
      FirebaseMessaging.onMessage.listen((m) {
        final n = m.notification;
        if (n != null) onForegroundMessage?.call(n.title ?? '', n.body ?? '');
      });
    } catch (e) {
      debugPrint('Push init failed: $e');
    }
  }

  /// Registers this device and saves its FCM target id on the user so
  /// the Cloud Functions can push order updates to it.
  Future<void> registerUser(String uid) async {
    try {
      _messaging.onRegistered.listen((target) {
        _db.collection('users').doc(uid).set({
          'fcmTokens': FieldValue.arrayUnion([target]),
        }, SetOptions(merge: true));
      });
      await _messaging.register();
    } catch (e) {
      debugPrint('FCM registration failed: $e');
    }
  }
}
