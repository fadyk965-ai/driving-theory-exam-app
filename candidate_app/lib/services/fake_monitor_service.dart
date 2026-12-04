import 'dart:async';
import '../constants.dart';
import '../models/attempt.dart';
import 'monitor_service.dart';


class FakeMonitorService implements MonitorService {
  static const _examId = 'e1';
  static const _examTitle = 'Fake exam';
  static const _total = 10;

  final Map<String, Attempt> _attempts = {};

  final StreamController<void> _changes = StreamController<void>.broadcast();
  Timer? _ticker;

  FakeMonitorService() {
    _putActive('u1', 'Ahmed');
    _putActive('u2', 'Sara');
    _putEnded();
  }

  // ---------- fake data ----------

  void _putActive(String uid, String name) {
    final id = Attempt.docId(_examId, uid);
    _attempts[id] = Attempt(
      id: id,
      examId: _examId,
      examTitle: _examTitle,
      candidateId: uid,
      candidateName: name,
      total: _total,
      answers: List<int>.filled(_total, -1),
      startedAt: DateTime.now(),
    );
  }

  void _putEnded() {
    final id = Attempt.docId(_examId, 'u3');
    final start = DateTime.now().subtract(const Duration(minutes: 30));
    _attempts[id] = Attempt(
      id: id,
      examId: _examId,
      examTitle: _examTitle,
      candidateId: 'u3',
      candidateName: 'Omar',
      score: 8,
      total: _total,
      answers: const [0, 0, 1, 0, 0, 0, 1, 0, 0, 0],
      currentIndex: _total - 1,
      startedAt: start,
      finishedAt: start.add(const Duration(minutes: 9)),
      timeTakenSeconds: 540,
      status: AttemptStatus.finished,
      notified: true,
    );
  }

  // ---------- simulation ----------

  void _ensureTicker() {
    _ticker ??= Timer.periodic(const Duration(seconds: 3), (_) => _tick());
  }

  void _tick() {
    var changed = false;
    for (final a in _attempts.values.toList()) {
      if (!a.isActive) continue;
      final answers = List<int>.from(a.answers);
      answers[a.currentIndex] = a.currentIndex % 3 == 0 ? 1 : 0;
      final next = a.currentIndex + 1;
      if (next >= a.total) {
        final now = DateTime.now();
        _attempts[a.id] = a.copyWith(
          answers: answers,
          score: answers.where((x) => x == 0).length,
          status: AttemptStatus.finished,
          finishedAt: now,
          timeTakenSeconds: now.difference(a.startedAt).inSeconds,
        );
      } else {
        _attempts[a.id] = a.copyWith(answers: answers, currentIndex: next);
      }
      changed = true;
    }
    if (changed) _changes.add(null);
  }

  /// Emits the current value first, then a fresh one after every change.
  Stream<T> _watch<T>(T Function() read) async* {
    _ensureTicker();
    yield read();
    await for (final _ in _changes.stream) {
      yield read();
    }
  }

  // ---------- MonitorService ----------

  @override
  Stream<List<Attempt>> watchActiveAttempts() => _watch(() {
        final list = _attempts.values.where((a) => a.isActive).toList()
          ..sort((a, b) => a.startedAt.compareTo(b.startedAt));
        return list;
      });

  @override
  Stream<Attempt?> watchAttempt(String attemptId) =>
      _watch<Attempt?>(() => _attempts[attemptId]);

  @override
  Stream<List<Attempt>> watchFinishedAttempts({String? examId}) =>
      _watch(() {
        final list = _attempts.values
            .where((a) => !a.isActive && (examId == null || a.examId == examId))
            .toList()
          ..sort((a, b) => (b.finishedAt ?? b.startedAt)
              .compareTo(a.finishedAt ?? a.startedAt));
        return list;
      });

  @override
  Stream<List<Attempt>> watchUnnotifiedEnded() => _watch(() => _attempts.values
      .where((a) => AttemptStatus.ended.contains(a.status) && !a.notified)
      .toList());

  @override
  Future<void> markNotified(String attemptId) async {
    final a = _attempts[attemptId];
    if (a == null || a.notified) return;
    _attempts[attemptId] = a.copyWith(notified: true);
    _changes.add(null);
  }
}