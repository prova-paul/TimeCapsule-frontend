import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

import '../theme/app_theme.dart';

/// A phone notification at a Capsule's Unlock Moment (docs/local-unlock-notifications.md).
class UnlockAlert {
  const UnlockAlert({required this.capsuleId, required this.title, required this.at});

  final String capsuleId;
  final String title;
  final DateTime at;
}

/// Where a tapped alert lands: Home, which plays the unlock animation for that Capsule.
String unlockPath(String capsuleId) => '/timeline?unlocked=${Uri.encodeQueryComponent(capsuleId)}';

/// Schedules alerts on the phone itself: they show even when the app is closed.
abstract interface class UnlockAlerts {
  /// False on the web and in tests: nothing is scheduled, and nothing is fetched for it.
  bool get enabled;

  /// Sends taps to [onTap]; returns the Capsule id when a tap on an alert launched the app.
  Future<String?> init(void Function(String capsuleId) onTap);

  /// Clears what was scheduled, then schedules [alerts] (so deleted Capsules lose theirs).
  Future<void> replaceAll(List<UnlockAlert> alerts);

  Future<void> clear();
}

/// The web and tests: the in-app bell is the only notice.
class NoUnlockAlerts implements UnlockAlerts {
  @override
  bool get enabled => false;

  @override
  Future<String?> init(void Function(String capsuleId) onTap) async => null;

  @override
  Future<void> replaceAll(List<UnlockAlert> alerts) async {}

  @override
  Future<void> clear() async {}
}

/// Android and iOS through flutter_local_notifications. Best effort: an alert never breaks the app.
class PhoneUnlockAlerts implements UnlockAlerts {
  final _plugin = FlutterLocalNotificationsPlugin();
  var _asked = false;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'capsule-unlocks',
      'Capsule unlocks',
      channelDescription: 'When a capsule is ready to open',
      importance: Importance.high,
      priority: Priority.high,
      icon: 'ic_stat_hourglass',
      color: AppColors.primary,
    ),
    iOS: DarwinNotificationDetails(),
  );

  @override
  bool get enabled => true;

  @override
  Future<String?> init(void Function(String capsuleId) onTap) async {
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_stat_hourglass'),
          // Asked on the first schedule, after login, not on the splash.
          iOS: DarwinInitializationSettings(requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false),
        ),
        onDidReceiveNotificationResponse: (r) {
          if (r.payload case final id? when id.isNotEmpty) onTap(id);
        },
      );
      final launch = await _plugin.getNotificationAppLaunchDetails();
      return launch?.didNotificationLaunchApp ?? false ? launch!.notificationResponse?.payload : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> replaceAll(List<UnlockAlert> alerts) async {
    try {
      await _plugin.cancelAll();
      if (alerts.isEmpty) return;
      if (!_asked) {
        _asked = true;
        await _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
        await _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()?.requestPermissions(alert: true, badge: true, sound: true);
      }
      for (final (i, a) in alerts.indexed) {
        await _plugin.zonedSchedule(
          id: i,
          title: 'Your capsule is ready 🎉',
          body: '"${a.title}" is ready to open',
          payload: a.capsuleId,
          // UTC instants need no time zone database.
          scheduledDate: tz.TZDateTime.from(a.at.toUtc(), tz.UTC),
          notificationDetails: _details,
          // shortcut: inexact, so Android may show it a few minutes late; add SCHEDULE_EXACT_ALARM if that matters.
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } catch (e) {
      debugPrint('Unlock alerts not scheduled: $e');
    }
  }

  @override
  Future<void> clear() async {
    try {
      await _plugin.cancelAll();
    } catch (_) {}
  }
}

/// `main` puts PhoneUnlockAlerts here on Android and iOS.
final unlockAlertsProvider = Provider<UnlockAlerts>((ref) => NoUnlockAlerts());
