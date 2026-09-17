import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// 로그아웃 본문 등 — 현재 기기 FCM 토큰. 없거나 실패하면 null.
Future<String?> currentFcmDeviceToken() async {
  if (kIsWeb) return null;
  try {
    final t = await FirebaseMessaging.instance.getToken();
    final s = t?.trim() ?? '';
    return s.isEmpty ? null : s;
  } catch (_) {
    return null;
  }
}
