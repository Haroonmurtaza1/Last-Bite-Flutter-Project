import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class ReminderService {
  ReminderService([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  static DateTime reminderTimeFor({
    required DateTime pickupStart,
    required DateTime pickupEnd,
    required DateTime now,
    Duration leadTime = const Duration(minutes: 15),
  }) {
    if (!pickupEnd.isAfter(now)) return pickupEnd;
    final candidate = pickupStart.subtract(leadTime);
    if (candidate.isAfter(now.add(const Duration(seconds: 5)))) {
      return candidate;
    }
    if (pickupStart.isAfter(now.add(const Duration(seconds: 5)))) {
      return pickupStart;
    }
    final fallback = now.add(const Duration(seconds: 10));
    return fallback.isBefore(pickupEnd) ? fallback : pickupEnd;
  }

  static int notificationIdFor(String slotId) => slotId.hashCode & 0x7fffffff;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
        macOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _initialized = true;
  }

  Future<String> schedulePickupReminder({
    required String slotId,
    required String shopName,
    required String category,
    required DateTime pickupStart,
    required DateTime pickupEnd,
    required String windowLabel,
  }) async {
    final now = DateTime.now();
    if (!pickupEnd.isAfter(now)) {
      return 'Pickup window has already ended.';
    }

    try {
      await _ensureInitialized();

      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        final android = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        final enabled = await android?.areNotificationsEnabled();
        if (enabled == false) {
          final granted = await android?.requestNotificationsPermission();
          if (granted == false) {
            return 'Reminder off: allow notifications in system settings.';
          }
        }
      } else if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
        final ios = _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
        final granted = await ios?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        if (granted == false) {
          return 'Reminder off: allow notifications in system settings.';
        }
      }

      final target = reminderTimeFor(
        pickupStart: pickupStart,
        pickupEnd: pickupEnd,
        now: DateTime.now(),
      );
      if (!target.isAfter(DateTime.now())) {
        return 'Pickup window is open now ($windowLabel).';
      }

      final scheduled = tz.TZDateTime.from(target.toUtc(), tz.UTC);
      await _plugin.zonedSchedule(
        id: notificationIdFor(slotId),
        title: 'LastBite pickup reminder',
        body: 'Collect your $category bag from $shopName ($windowLabel).',
        scheduledDate: scheduled,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'lastbite_pickup_reminders',
            'Pickup reminders',
            channelDescription: 'Local reminders for reserved food bag pickups',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
          macOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: slotId,
      );
      return 'Local pickup reminder set on this device.';
    } catch (_) {
      return 'Reservation saved, but local reminder could not be scheduled.';
    }
  }
}
