import 'dart:async';
import '../constants.dart';
import '../models/attempt.dart';
import 'attempt_service.dart';

class FakeAttemptService implements AttemptService {
  static const _fakeUid = 'fake-candidate';
  static const _fakeName = 'Fake Candidate';
  static const _total = 10;
  static const _correctIndex = 0;

  final Map<String, Attempt> _attempts = {};
  final Map<String, StreamController<Attempt?>> _controllers = {};

  Future<void> _latency() =>
      Future.delayed(const Duration(milliseconds: 300));

  StreamController<Attempt?> _controller(String examId) => _controllers
      .putIfAbsent(examId, () => StreamController<Attempt?>.broadcast());

  /// Stores the new version and tells every listener
  void _emit(String examId, Attempt a) {
    _attempts[examId] = a;
    _controller(examId).add(a);
  }

  AttemptResult _resultOf(Attempt a) => AttemptResult(
        score: a.score,
        total: a.total,
        showFinalScore: a.examId != 'hidden',
        status: a.status,
      );

  @override
  Future<StartResult> startAttempt(String examId) async {
    await _latency();
    if (examId == 'full') return StartResult.full;
    if (examId == 'taken' || _attempts.containsKey(examId)) {
      return StartResult.alreadyTaken;
    }
    _emit(
      examId,
      Attempt(
        id: Attempt.docId(examId, _fakeUid),
        examId: examId,
        examTitle: 'Fake exam',
        candidateId: _fakeUid,
        candidateName: _fakeName,
        total: _total,
        answers: List<int>.filled(_total, -1),
        startedAt: DateTime.now(),
      ),
    );
    return StartResult.started;
  }

  @override
  Stream<Attempt?> watchMyAttempt(String examId) async* {
    yield _attempts[examId]; // current value first
    yield* _controller(examId).stream; // then every change
  }

  @override
  Future<void> saveAnswer(
      String examId, int questionIndex, int optionIndex) async {
    final a = _attempts[examId];
    if (a == null || !a.isActive) return; // late tap after the exam ended
    final answers = List<int>.from(a.answers);
    answers[questionIndex] = optionIndex;
    _emit(examId, a.copyWith(answers: answers, currentIndex: questionIndex));
  }

  @override
  Future<void> setCurrentIndex(String examId, int index) async {
    final a = _attempts[examId];
    if (a == null || !a.isActive) return;
    _emit(examId, a.copyWith(currentIndex: index));
  }

  Future<AttemptResult> _end(String examId, String status) async {
    await _latency();
    final a = _attempts[examId];
    if (a == null) throw StateError('No attempt for exam $examId');
    if (!a.isActive) return _resultOf(a); // already over, same result
    final now = DateTime.now();
    final ended = a.copyWith(
      status: status,
      score: status == AttemptStatus.left
          ? 0
          : a.answers.where((x) => x == _correctIndex).length,
      finishedAt: now,
      timeTakenSeconds: now.difference(a.startedAt).inSeconds,
    );
    _emit(examId, ended);
    return _resultOf(ended);
  }

  @override
  Future<AttemptResult> finishAttempt(String examId) =>
      _end(examId, AttemptStatus.finished);

  @override
  Future<AttemptResult> timeoutAttempt(String examId) =>
      _end(examId, AttemptStatus.timeout);

  @override
  Future<void> leaveAttempt(String examId) async {
    await _end(examId, AttemptStatus.left);
  }
}