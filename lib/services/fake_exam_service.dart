import 'dart:async';
import '../models/exam.dart';
import '../models/question.dart';
import 'exam_service.dart';

class FakeExamService implements ExamService {
  final _changes = StreamController<void>.broadcast();
  static const _d = Duration(milliseconds: 500);

  final List<Exam> _exams = [
    Exam(
        id: 'e1',
        title: 'Mock Exam 1',
        categoryId: 'c1',
        date: DateTime.now().add(const Duration(days: 1)),
        questionCount: 10),
    Exam(
        id: 'e2',
        title: 'Mock Exam 2',
        categoryId: 'c2',
        date: DateTime.now().add(const Duration(days: 3)),
        questionCount: 10),
  ];

  List<Question> _fakeQuestions() => List.generate(
      10,
      (i) => Question(
          id: 'q$i',
          text: 'Sample question ${i + 1}?',
          options: const ['Option A', 'Option B', 'Option C', 'Option D'],
          correctIndex: i % 4,
          order: i));

  @override
  Stream<List<Exam>> watchExamsByCategory(String categoryId) async* {
    List<Exam> pick() =>
        _exams.where((e) => e.categoryId == categoryId).toList()
          ..sort((a, b) => a.date.compareTo(b.date));
    await Future.delayed(_d);
    yield pick();
    await for (final _ in _changes.stream) {
      yield pick();
    }
  }

  @override
  Future<List<Exam>> searchExamsByDate(DateTime day,
      {String? categoryId}) async {
    await Future.delayed(_d);
    return _exams
        .where((e) =>
            e.date.year == day.year &&
            e.date.month == day.month &&
            e.date.day == day.day &&
            (categoryId == null || e.categoryId == categoryId))
        .toList();
  }

  @override
  Stream<Exam?> watchExam(String examId) async* {
    Exam? find() {
      for (final e in _exams) {
        if (e.id == examId) return e;
      }
      return null;
    }

    await Future.delayed(_d);
    yield find();
    await for (final _ in _changes.stream) {
      yield find();
    }
  }

  @override
  Future<List<Question>> getQuestions(String examId) async {
    await Future.delayed(_d);
    return _fakeQuestions();
  }

  @override
  Future<String> createExam(Exam exam, List<Question> questions) async {
    await Future.delayed(_d);
    final id = 'e${_exams.length + 1}';
    _exams.add(Exam(
        id: id,
        title: exam.title,
        categoryId: exam.categoryId,
        date: exam.date,
        durationMinutes: exam.durationMinutes,
        questionCount: questions.length));
    _changes.add(null);
    return id;
  }

  @override
  Future<void> deleteExam(String examId) async {
    await Future.delayed(_d);
    _exams.removeWhere((e) => e.id == examId);
    _changes.add(null);
  }
}
