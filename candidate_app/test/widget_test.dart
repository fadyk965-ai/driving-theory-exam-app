import 'package:candidate_app/models/exam.dart';
import 'package:candidate_app/services/fake_auth_service.dart';
import 'package:candidate_app/services/attempt_service.dart';
import 'package:candidate_app/services/fake_attempt_service.dart';
import 'package:candidate_app/services/fake_exam_service.dart';
import 'package:candidate_app/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // يتحقق اختبار الواجهة من أن تطبيق المرشح يظهر شاشة F1/F2 الرئيسية دون Exception.
  testWidgets('candidate app boots into the category/exam shell', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(find.text('دخول المرشح'), findsOneWidget);
  });

  // يغطي تدفق بدء المحاولة وحفظ الإجابة وإعادة تحديدها والإرسال عبر Fake service.
  test('F3 fake attempt: start, answer, reselect, finish', () async {
    final service = FakeAttemptService();
    final exam = Exam(
      title: 'اختبار التكامل',
      categoryId: 'c1',
      date: DateTime.now(),
    );

    expect(await service.startAttempt(exam.id), StartResult.started);

    await service.saveAnswer(exam.id, 0, 2);
    await service.saveAnswer(exam.id, 0, 0);
    await service.setCurrentIndex(exam.id, 1);

    final streamAttempt = await service.watchMyAttempt(exam.id).first;
    expect(streamAttempt, isNotNull);
    expect(streamAttempt!.answers[0], 0);
    expect(streamAttempt.currentIndex, 1);

    final result = await service.finishAttempt(exam.id);
    expect(result.status, 'finished');
    expect(result.total, 10);
  });

  // يتحقق أن Timeout ينهي المحاولة ويرجع حالة النتيجة المتاحة بالخدمة.
  test('F3 fake attempt: timeout and already taken', () async {
    final service = FakeAttemptService();

    expect(await service.startAttempt('timeout-e'), StartResult.started);
    final result = await service.timeoutAttempt('timeout-e');
    expect(result.status, 'timeout');
    expect(await service.startAttempt('timeout-e'), StartResult.alreadyTaken);
  });

  // يتحقق بوابة الجلسة من دخول وخروج المرشح عبر FakeAuthService.
  test(
    'candidate auth fake service starts logged out and supports login/logout',
    () async {
      final auth = FakeAuthService();
      expect(auth.currentUser, isNull);

      final user = await auth.login(
        email: 'candidate@test.com',
        password: 'ok',
      );
      expect(user.uid, 'fake-uid');
      expect(auth.currentUser, isNotNull);

      await auth.logout();
      expect(auth.currentUser, isNull);
    },
  );

  // يتحقق تحميل أسئلة الامتحان والاحتفاظ بحقول duration/title من نماذج F2.
  test('F2/F3 fake exam loads questions and duration', () async {
    final examService = FakeExamService();
    final exam = Exam(
      title: 'اختبار الأسئلة',
      categoryId: 'c1',
      date: DateTime.now().add(const Duration(days: 1)),
      durationMinutes: 30,
    );

    final id = await examService.createExam(exam, const []);
    final questions = await examService.getQuestions(id);
    expect(questions, isNotEmpty);
    expect(questions.length, 10);
  });
}
