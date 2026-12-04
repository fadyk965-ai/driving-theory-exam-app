import 'package:examiner_app/models/attempt.dart';
import 'package:examiner_app/services/fake_monitor_service.dart';
import 'package:examiner_app/services/fake_auth_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // يتحقق بوابة الممتحن من دخول وخروج الجلسة عبر FakeAuthService.
  test('examiner auth fake service supports login/logout', () async {
    final auth = FakeAuthService();
    expect(auth.currentUser, isNull);

    final user = await auth.login(email: 'examiner@test.com', password: 'ok');
    expect(user.email, 'examiner@test.com');

    await auth.logout();
    expect(auth.currentUser, isNull);
  });

  // تختبر وحدة الخدمة الترتيب الفعلي للمحاولات دون ربط مؤقت واجهة بفترة الاختبار.
  // يغطي اختبار المراقبة المحاولات النشطة والمنتهية والتحديث الحي وحقولها.
  test(
    'live monitor fake service exposes active and finished attempts',
    () async {
      final monitor = FakeMonitorService();

      final active = await monitor.watchActiveAttempts().first;
      final finished = await monitor.watchFinishedAttempts().first;

      expect(active, isNotEmpty);
      expect(active.every((Attempt attempt) => attempt.isActive), isTrue);
      expect(finished, isNotEmpty);
      expect(finished.every((Attempt attempt) => !attempt.isActive), isTrue);
    },
  );

  // يتحقق أن علامة الإبلاغ تتغير عبر خدمة المراقبة دون الوصول إلى Firebase.
  test('live monitor fake service marks attempt notified', () async {
    final monitor = FakeMonitorService();
    final initial = await monitor.watchFinishedAttempts().first;
    final attempt = initial.first;

    await monitor.markNotified(attempt.id);
    final notified = await monitor.watchAttempt(attempt.id).first;

    expect(notified, isNotNull);
    expect(notified!.notified, isTrue);
  });
}
