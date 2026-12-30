import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as timezone_data;
import 'package:timezone/timezone.dart' as timezone;

import '../models/transaction.dart';

class RecurringReminderService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    timezone_data.initializeTimeZones();
    final zoneName = await FlutterTimezone.getLocalTimezone();
    timezone.setLocalLocation(timezone.getLocation(zoneName));
    await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _initialized = true;
  }

  Future<bool> requestPermission() async {
    try {
      await initialize();
      final android = await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      final ios = await _plugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, badge: true, sound: true);
      return android ?? ios ?? true;
    } catch (_) {
      return false;
    }
  }

  Future<void> scheduleFor(List<Transaction> transactions) async {
    try {
      await initialize();
      final pending = await _plugin.pendingNotificationRequests();
      final templates =
          transactions.where((item) => item.recurring && !item.income).toList();
      final templateIds = templates.map((item) => item.id).toSet();
      for (final request in pending) {
        final payload = request.payload;
        if (payload != null &&
            payload.startsWith('sv-recurring:') &&
            !templateIds.contains(
                payload.substring('sv-recurring:'.length).split(':').first)) {
          await _plugin.cancel(request.id);
        }
      }

      for (final template in templates) {
        final tag = 'sv-recurring:${template.id}:';
        for (final request in pending
            .where((item) => item.payload?.startsWith(tag) ?? false)) {
          await _plugin.cancel(request.id);
        }
        var due = nextMonthlyOccurrence(template.date);
        if (due == null) continue;
        for (var count = 0; count < 12; count++) {
          final scheduledDue = due;
          if (scheduledDue == null) break;
          final remindAt = DateTime(
              scheduledDue.year, scheduledDue.month, scheduledDue.day - 3, 9);
          if (remindAt.isAfter(DateTime.now())) {
            final dateTag =
                '${scheduledDue.year}-${scheduledDue.month.toString().padLeft(2, '0')}';
            await _plugin.zonedSchedule(
              _notificationId('${template.id}:$dateTag'),
              'Despesa próxima: ${template.title}',
              'Vence em 3 dias · ${formatMoney(template.amount)}',
              timezone.TZDateTime.from(remindAt, timezone.local),
              const NotificationDetails(
                android: AndroidNotificationDetails(
                  'sv_recurring_bills',
                  'Despesas recorrentes',
                  channelDescription: 'Lembretes de despesas mensais',
                  importance: Importance.defaultImportance,
                  priority: Priority.defaultPriority,
                ),
                iOS: DarwinNotificationDetails(),
              ),
              androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
              payload: '$tag$dateTag',
            );
          }
          final nextMonth =
              scheduledDue.month == 12 ? 1 : scheduledDue.month + 1;
          final nextYear = scheduledDue.month == 12
              ? scheduledDue.year + 1
              : scheduledDue.year;
          final lastDay = DateTime(nextYear, nextMonth + 1, 0).day;
          due =
              DateTime(nextYear, nextMonth, scheduledDue.day.clamp(1, lastDay));
        }
      }
    } catch (_) {
      // Notification permission or platform setup can be unavailable; recurring
      // transaction generation remains independent of reminder delivery.
    }
  }

  int _notificationId(String value) {
    var hash = 0x811c9dc5;
    for (final codeUnit in value.codeUnits) {
      hash = ((hash ^ codeUnit) * 0x01000193) & 0x7fffffff;
    }
    return hash;
  }
}
