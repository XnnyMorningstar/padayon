import 'dart:io';

import 'package:flutter/services.dart';

/// Snapshot of what Android has allowed PADAYON to do.
class NativeStatus {
  const NativeStatus({
    this.overlay = false,
    this.notifications = false,
    this.battery = false,
    this.enabled = false,
    this.running = false,
  });

  /// "Display over other apps" — needed to pop the quiz up after unlock.
  final bool overlay;
  final bool notifications;

  /// Excluded from battery optimization, so Android won't kill the listener.
  final bool battery;

  /// User switched the unlock quiz on.
  final bool enabled;

  /// The background listener is currently alive.
  final bool running;

  bool get ready => overlay && enabled;

  factory NativeStatus.fromMap(Map m) => NativeStatus(
        overlay: m['overlay'] == true,
        notifications: m['notifications'] == true,
        battery: m['battery'] == true,
        enabled: m['enabled'] == true,
        running: m['running'] == true,
      );
}

/// Bridge to the Kotlin code in android/app/src/main/kotlin/.../MainActivity.kt
class NativeBridge {
  static const _ch = MethodChannel('padayon/native');
  static bool get supported => Platform.isAndroid;

  static Future<NativeStatus> status() async {
    if (!supported) return const NativeStatus();
    final m = await _ch.invokeMethod<Map>('getStatus');
    return NativeStatus.fromMap(m ?? const {});
  }

  static Future<void> requestOverlay() => _call('requestOverlay');
  static Future<void> requestNotifications() => _call('requestNotifications');
  static Future<void> requestBattery() => _call('requestBattery');
  static Future<void> previewQuiz() => _call('previewQuiz');
  static Future<void> setEnabled(bool on) => _call('setEnabled', on);

  static Future<void> _call(String m, [Object? arg]) async {
    if (!supported) return;
    await _ch.invokeMethod(m, arg);
  }

  /// Used by the unlock quiz to dismiss itself.
  static const _quiz = MethodChannel('padayon/quiz');
  static Future<void> closeQuiz() async {
    try {
      await _quiz.invokeMethod('close');
    } catch (_) {
      await SystemNavigator.pop();
    }
  }
}
