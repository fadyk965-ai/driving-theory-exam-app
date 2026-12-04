import 'package:flutter/foundation.dart';
import 'notification_service.dart';


class FakeNotificationService implements NotificationService {
  bool _listening = false;

  @override
  Future<void> init() async => debugPrint('FakeNotificationService: init');

  @override
  Future<void> startListening() async {
    if (_listening) return;
    _listening = true;
    debugPrint('FakeNotificationService: listening (nothing is shown)');
  }

  @override
  Future<void> stopListening() async {
    _listening = false;
    debugPrint('FakeNotificationService: stopped');
  }
}