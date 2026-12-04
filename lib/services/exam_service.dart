import '../models/exam.dart';
import '../models/question.dart';

abstract class ExamService {
  /// Live list, ordered by date ascending.
  Stream<List<Exam>> watchExamsByCategory(String categoryId);

  /// Exams whose date falls inside [day] (00:00:00 to 23:59:59.999),
  /// optionally restricted to one category.
  Future<List<Exam>> searchExamsByDate(DateTime day, {String? categoryId});

  Stream<Exam?> watchExam(String examId);

  /// Ordered by the `order` field.
  Future<List<Question>> getQuestions(String examId);

  /// Writes exam + all questions atomically. Returns the new exam id.
  /// questionCount and activeCandidates are set by the service.
  Future<String> createExam(Exam exam, List<Question> questions);

  /// Deletes the exam and its questions.
  Future<void> deleteExam(String examId);
}
