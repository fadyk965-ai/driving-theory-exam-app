import 'package:cloud_firestore/cloud_firestore.dart';
import '../constants.dart';
import '../models/exam.dart';
import '../models/question.dart';
import 'exam_service.dart';

class FirebaseExamService implements ExamService {
  final FirebaseFirestore _db;
  FirebaseExamService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _exams =>
      _db.collection(Col.exams);

  List<Exam> _toExams(QuerySnapshot<Map<String, dynamic>> s) =>
      s.docs.map((d) => Exam.fromMap(d.data(), d.id)).toList();

  // ---------- read side ----------

  /// Needs composite index: categoryId ASC + date ASC.
  @override
  Stream<List<Exam>> watchExamsByCategory(String categoryId) => _exams
      .where(F.categoryId, isEqualTo: categoryId)
      .orderBy(F.date)
      .snapshots()
      .map(_toExams);

  /// Range query on `date`. Without a category it uses the automatic
  /// single-field index. With a category (equality first, then range)
  /// it uses the same composite index as watchExamsByCategory.
  @override
  Future<List<Exam>> searchExamsByDate(DateTime day,
      {String? categoryId}) async {
    final startOfDay = DateTime(day.year, day.month, day.day);
    final endOfDay = DateTime(day.year, day.month, day.day, 23, 59, 59, 999);

    Query<Map<String, dynamic>> q = _exams;
    if (categoryId != null) q = q.where(F.categoryId, isEqualTo: categoryId);
    q = q
        .where(F.date, isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
        .where(F.date, isLessThanOrEqualTo: Timestamp.fromDate(endOfDay))
        .orderBy(F.date);
    return _toExams(await q.get());
  }

  @override
  Stream<Exam?> watchExam(String examId) => _exams
      .doc(examId)
      .snapshots()
      .map((d) => d.exists ? Exam.fromMap(d.data()!, d.id) : null);

  @override
  Future<List<Question>> getQuestions(String examId) async {
    final s = await _exams
        .doc(examId)
        .collection(Col.questions)
        .orderBy(F.order)
        .get();
    return s.docs.map((d) => Question.fromMap(d.data(), d.id)).toList();
  }

  // ---------- write side ----------

  /// One WriteBatch = all-or-nothing: an exam never exists without its
  /// questions. Limit is 500 operations per batch (exam + 499 questions).
  @override
  Future<String> createExam(Exam exam, List<Question> questions) async {
    if (questions.length > 499) {
      throw Exception('An exam can have at most 499 questions.');
    }
    final examRef = _exams.doc();
    final batch = _db.batch();

    final data = exam.toMap()
      ..[F.questionCount] = questions.length
      ..[F.activeCandidates] = <String>[];
    batch.set(examRef, data);

    for (var i = 0; i < questions.length; i++) {
      final q = questions[i];
      batch.set(
          examRef.collection(Col.questions).doc(),
          Question(
                  text: q.text,
                  options: q.options,
                  correctIndex: q.correctIndex,
                  order: i)
              .toMap());
    }
    await batch.commit();
    return examRef.id;
  }

  /// Firestore does NOT delete subcollections with their parent, so the
  /// questions are deleted explicitly in the same batch.
  @override
  Future<void> deleteExam(String examId) async {
    final examRef = _exams.doc(examId);
    final questions = await examRef.collection(Col.questions).get();
    final batch = _db.batch();
    for (final d in questions.docs) {
      batch.delete(d.reference);
    }
    batch.delete(examRef);
    await batch.commit();
  }
}
