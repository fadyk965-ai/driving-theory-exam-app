import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import '../constants.dart';
import '../models/attempt.dart';
import 'monitor_service.dart';

class FirebaseMonitorService implements MonitorService {
  final FirebaseFirestore _db;
  FirebaseMonitorService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _attempts =>
      _db.collection(Col.attempts);

  List<Attempt> _toAttempts(QuerySnapshot<Map<String, dynamic>> s) =>
      s.docs.map((d) => Attempt.fromMap(d.data(), d.id)).toList();

  @override
  Stream<List<Attempt>> watchActiveAttempts() => _attempts
      .where(F.status, isEqualTo: AttemptStatus.active)
      .snapshots()
      .map((s) => _toAttempts(s)
        ..sort((a, b) => a.startedAt.compareTo(b.startedAt)));

 
  @override
  Stream<Attempt?> watchAttempt(String attemptId) => _attempts
      .doc(attemptId)
      .snapshots()
      .map((d) => d.exists ? Attempt.fromMap(d.data()!, d.id) : null);

  @override
  Stream<List<Attempt>> watchFinishedAttempts({String? examId}) {
    Query<Map<String, dynamic>> q =
        _attempts.where(F.status, whereIn: AttemptStatus.ended);
    if (examId != null) q = q.where(F.examId, isEqualTo: examId);
    return q.snapshots().map((s) => _toAttempts(s)
      ..sort((a, b) => (b.finishedAt ?? b.startedAt)
          .compareTo(a.finishedAt ?? a.startedAt)));
  }

  @override
  Stream<List<Attempt>> watchUnnotifiedEnded() => _attempts
      .where(F.status, whereIn: AttemptStatus.ended)
      .where(F.notified, isEqualTo: false)
      .snapshots()
      .map(_toAttempts);


  @override
  Future<void> markNotified(String attemptId) async {
    try {
      await _attempts.doc(attemptId).update({F.notified: true});
    } on FirebaseException catch (e) {
      if (e.code != 'not-found') rethrow;
    }
  }
}