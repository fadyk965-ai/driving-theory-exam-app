import '../models/attempt.dart';

/// when a candidate pressed "Start"
enum StartResult {
  started, 
  alreadyTaken, 
  full, 
}

///  result screen once  exam is over
class AttemptResult {
  final int score;
  final int total;
  final bool showFinalScore; 
  final String status; 

  const AttemptResult({
    required this.score,
    required this.total,
    required this.showFinalScore,
    required this.status,
  });

  int get percentage => total == 0 ? 0 : (score * 100 / total).round();
}

abstract class AttemptService {
  Future<StartResult> startAttempt(String examId);
  Stream<Attempt?> watchMyAttempt(String examId);
  Future<void> saveAnswer(String examId, int questionIndex, int optionIndex);
  Future<void> setCurrentIndex(String examId, int index);
  Future<AttemptResult> finishAttempt(String examId);
  Future<AttemptResult> timeoutAttempt(String examId);
  Future<void> leaveAttempt(String examId);
}