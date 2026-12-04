import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../models/attempt.dart';
import '../services/monitor_service.dart';
import '../services/notification_service.dart';

class LocalNotificationService implements NotificationService {
  static const _channelId = 'exam_results';
  static const _channelName = 'Exam results';
  static const _channelDescription =
      'A candidate finished, left or ran out of time';

  final MonitorService _monitor;
  final FlutterLocalNotificationsPlugin _plugin;

  LocalNotificationService({
    required MonitorService monitor,
    FlutterLocalNotificationsPlugin? plugin,
  })  : _monitor = monitor,
        _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  bool _ready = false;
  StreamSubscription<List<Attempt>>? _sub;

  final Set<String> _shown = {};

  @override
  Future<void> init() async {
    if (_ready) return;

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _plugin.initialize(
      settings: const InitializationSettings(android: android),
    );

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelId,
        _channelName,
        description: _channelDescription,
        importance: Importance.high,
      ),
    );
    _ready = true;
  }

  @override
  Future<void> startListening() async {
    await init();
    if (_sub != null) return; // already listening
    _sub = _monitor.watchUnnotifiedEnded().listen(
      _onAttempts,
      onError: (Object e) => debugPrint('Notification stream error: $e'),
    );
  }

  @override
  Future<void> stopListening() async {
    await _sub?.cancel();
    _sub = null;
  }

  Future<void> _onAttempts(List<Attempt> attempts) async {
    for (final a in attempts) {
      if (!_shown.add(a.id)) continue; 

      try {
        await _show(a);
      } catch (e) {
        _shown.remove(a.id); // try again on the next emission
        debugPrint('Could not show the notification of ${a.id}: $e');
        continue;
      }

      try {
        await _monitor.markNotified(a.id);
      } catch (e) {
        debugPrint('Could not mark ${a.id} as notified: $e');
      }
    }
  }

  Future<void> _show(Attempt a) {
    final m = buildResultMessage(a);
    return _plugin.show(
      id: a.id.hashCode & 0x7fffffff, // positive int, one per attempt
      title: m.title,
      body: m.body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  }
}