import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../constants.dart';
import '../models/attempt.dart';
import '../models/exam.dart';
import '../models/question.dart';
import 'attempt_service.dart';

class FirebaseAttemptService implements AttemptService {
  static const int maxActiveCandidates = 2;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  FirebaseAttemptService({FirebaseFirestore? db, FirebaseAuth? auth})
      : _db = db ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  DocumentReference<Map<String, dynamic>> _examRef(String examId) =>
      _db.collection(Col.exams).doc(examId);

  DocumentReference<Map<String, dynamic>> _attemptRef(
          String examId, String uid) =>
      _db.collection(Col.attempts).doc(Attempt.docId(examId, uid));

  User get _user {
    final u = _auth.currentUser;
    if (u == null) throw StateError('No signed-in candidate');
    return u;
  }

  
  @override
  Future<StartResult> startAttempt(String examId) async {
    final user = _user;
    final uid = user.uid;
    final examRef = _examRef(examId);
    final attemptRef = _attemptRef(examId, uid);
    final userRef = _db.collection(Col.users).doc(uid);

    return _db.runTransaction<StartResult>((tx) async {
      // READS
      final attemptSnap = await tx.get(attemptRef);
      final examSnap = await tx.get(examRef);
      final userSnap = await tx.get(userRef);

      // DECISIONS
      if (attemptSnap.exists) return StartResult.alreadyTaken;
      if (!examSnap.exists) throw StateError('Exam $examId does not exist');

      final exam = Exam.fromMap(examSnap.data()!, examSnap.id);
      final active = List<String>.from(exam.activeCandidates);
      if (!active.contains(uid) && active.length >= maxActiveCandidates) {
        return StartResult.full;
      }

      // WRITES 
      if (!active.contains(uid)) active.add(uid);
      tx.update(examRef, {F.activeCandidates: active});

      final name = (userSnap.data()?[F.name] as String?) ??
          user.displayName ??
          user.email ??
          'Candidate';

      final attempt = Attempt(
        examId: examId,
        examTitle: exam.title,
        candidateId: uid,
        candidateName: name,
        total: exam.questionCount,
        answers: List<int>.filled(exam.questionCount, -1), // -1 = unanswered
        startedAt: DateTime.now(), 
      );
      tx.set(attemptRef,
          attempt.toMap()..[F.startedAt] = FieldValue.serverTimestamp());

      return StartResult.started;
    });
  }

 
  Future<void> releaseSlot(String examId, String uid) =>
      _examRef(examId).update({
        F.activeCandidates: FieldValue.arrayRemove([uid]),
      });


  @override
  Stream<Attempt?> watchMyAttempt(String examId) =>
      _attemptRef(examId, _user.uid)
          .snapshots()
          .map((d) => d.exists ? Attempt.fromMap(d.data()!, d.id) : null);


  Future<void> _updateIfActive(
    String examId,
    Map<String, dynamic> Function(Attempt a) changes,
  ) {
    final ref = _attemptRef(examId, _user.uid);
    return _db.runTransaction<void>((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final a = Attempt.fromMap(snap.data()!, snap.id);
      if (!a.isActive) return; // exam already over
      tx.update(ref, changes(a));
    });
  }

  @override
  Future<void> saveAnswer(
          String examId, int questionIndex, int optionIndex) =>
      _updateIfActive(examId, (a) {
        if (questionIndex < 0 || questionIndex >= a.answers.length) {
          throw RangeError.index(questionIndex, a.answers, 'questionIndex');
        }
        final answers = List<int>.from(a.answers)
          ..[questionIndex] = optionIndex;
        return {F.answers: answers, F.currentIndex: questionIndex};
      });

  @override
  Future<void> setCurrentIndex(String examId, int index) =>
      _updateIfActive(examId, (a) => {F.currentIndex: index});

  
  Future<List<int>> _correctIndexes(String examId) async {
    final s = await _examRef(examId)
        .collection(Col.questions)
        .orderBy(F.order)
        .get();
    return s.docs
        .map((d) => Question.fromMap(d.data(), d.id).correctIndex)
        .toList();
  }

  int _score(List<int> answers, List<int> correct) {
    var score = 0;
    for (var i = 0; i < answers.length && i < correct.length; i++) {
      if (answers[i] != -1 && answers[i] == correct[i]) score++;
    }
    return score;
  }

  Future<AttemptResult> _end(String examId, String newStatus) async {
    final uid = _user.uid;
    final examRef = _examRef(examId);
    final attemptRef = _attemptRef(examId, uid);

    final correct = newStatus == AttemptStatus.left
        ? const <int>[]
        : await _correctIndexes(examId);

    return _db.runTransaction<AttemptResult>((tx) async {
      final attemptSnap = await tx.get(attemptRef);
      final examSnap = await tx.get(examRef);
      if (!attemptSnap.exists) {
        throw StateError('No attempt for exam $examId');
      }
      final attempt = Attempt.fromMap(attemptSnap.data()!, attemptSnap.id);
      final exam = examSnap.exists
          ? Exam.fromMap(examSnap.data()!, examSnap.id)
          : null;
      final showFinal = exam?.showFinalScore ?? true;

      if (!attempt.isActive) {
        return AttemptResult(
          score: attempt.score,
          total: attempt.total,
          showFinalScore: showFinal,
          status: attempt.status,
        );
      }

      // compute
      final score = newStatus == AttemptStatus.left
          ? 0
          : _score(attempt.answers, correct);
      var seconds = DateTime.now().difference(attempt.startedAt).inSeconds;
      if (seconds < 0) seconds = 0; 
      if (exam != null && seconds > exam.durationMinutes * 60) {
        seconds = exam.durationMinutes * 60; // never more than the duration
      }

      // ---- WRITES ----
      tx.update(attemptRef, {
        F.status: newStatus,
        F.score: score,
        F.finishedAt: FieldValue.serverTimestamp(),
        F.timeTakenSeconds: seconds,
      });
      if (exam != null) {
        tx.update(examRef, {
          F.activeCandidates: FieldValue.arrayRemove([uid]),
        });
      }

      return AttemptResult(
        score: score,
        total: attempt.total,
        showFinalScore: showFinal,
        status: newStatus,
      );
    });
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