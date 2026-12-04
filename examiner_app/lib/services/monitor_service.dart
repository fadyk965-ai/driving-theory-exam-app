import '../models/attempt.dart';


abstract class MonitorService {
  Stream<List<Attempt>> watchActiveAttempts();

  Stream<Attempt?> watchAttempt(String attemptId);


  Stream<List<Attempt>> watchFinishedAttempts({String? examId});

  Stream<List<Attempt>> watchUnnotifiedEnded();

  Future<void> markNotified(String attemptId);
}