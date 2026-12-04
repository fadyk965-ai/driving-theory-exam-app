import 'package:cloud_firestore/cloud_firestore.dart';
import '../constants.dart';

class Exam {
  final String id;
  final String title;
  final String categoryId;
  final DateTime date;
  final int durationMinutes;
  final int questionCount;
  final List<String> activeCandidates;
  final bool showFinalScore; 
  const Exam({
    this.id = '',
    required this.title,
    required this.categoryId,
    required this.date,
    this.durationMinutes = 20,
    this.questionCount = 0,
    this.activeCandidates = const [],
    this.showFinalScore = true,
  });

  Map<String, dynamic> toMap() => {
        F.title: title,
        F.categoryId: categoryId,
        F.date: Timestamp.fromDate(date),
        F.durationMinutes: durationMinutes,
        F.questionCount: questionCount,
        F.activeCandidates: activeCandidates,
        F.showFinalScore: showFinalScore,
      };

  factory Exam.fromMap(Map<String, dynamic> m, String id) => Exam(
        id: id,
        title: m[F.title] ?? '',
        categoryId: m[F.categoryId] ?? '',
        date: (m[F.date] as Timestamp?)?.toDate() ?? DateTime.now(),
        durationMinutes: m[F.durationMinutes] ?? 20,
        questionCount: m[F.questionCount] ?? 0,
        activeCandidates: List<String>.from(m[F.activeCandidates] ?? const []),
        showFinalScore: m[F.showFinalScore] ?? true,
      );
}