import '../constants.dart';
import '../models/attempt.dart';


abstract class NotificationService {
  Future<void> init();
  Future<void> startListening();
  Future<void> stopListening();
}

class ResultMessage {
  final String title;
  final String body;
  const ResultMessage(this.title, this.body);
}

/// 750 -> "12m 30s", 45 -> "45s".
String formatDuration(int seconds) {
  final m = seconds ~/ 60;
  final s = seconds % 60;
  return m == 0 ? '${s}s' : '${m}m ${s}s';
}


ResultMessage buildResultMessage(Attempt a) {
  final who = a.candidateName.isEmpty ? 'A candidate' : a.candidateName;
  final exam = a.examTitle.isEmpty ? 'the exam' : a.examTitle;
  final details =
      'Score ${a.score}/${a.total} - Time ${formatDuration(a.timeTakenSeconds)}';

  if (a.status == AttemptStatus.timeout) {
    return ResultMessage('$who ran out of time on $exam', details);
  }
  if (a.status == AttemptStatus.left) {
    return ResultMessage('$who left $exam', details);
  }
  return ResultMessage('$who finished $exam', details);
}