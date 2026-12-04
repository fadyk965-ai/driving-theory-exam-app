import 'package:cloud_firestore/cloud_firestore.dart';
import '../constants.dart';

class Attempt {
  final String id;
  final String examId;
  final String examTitle; 
  final String candidateId;
  final String candidateName; 
  final int score;
  final int total;
  final List<int> answers; 
  final int currentIndex; 
  final DateTime startedAt;
  final DateTime? finishedAt;
  final int timeTakenSeconds; 
  final String status; 
  final bool notified;

  const Attempt({
    this.id = '',
    required this.examId,
    this.examTitle = '',
    required this.candidateId,
    this.candidateName = '',
    this.score = 0,
    this.total = 0,
    this.answers = const [],
    this.currentIndex = 0,
    required this.startedAt,
    this.finishedAt,
    this.timeTakenSeconds = 0,
    this.status = AttemptStatus.active,
    this.notified = false,
  });

  
  static String docId(String examId, String candidateId) =>
      '${examId}_$candidateId';

  bool get isActive => status == AttemptStatus.active;
  int get answeredCount => answers.where((a) => a != -1).length;

   Attempt copyWith({
    int? score,
    int? total,
    List<int>? answers,
    int? currentIndex,
    DateTime? finishedAt,
    int? timeTakenSeconds,
    String? status,
    bool? notified,
  }) =>
      Attempt(
        id: id,
        examId: examId,
        examTitle: examTitle,
        candidateId: candidateId,
        candidateName: candidateName,
        score: score ?? this.score,
        total: total ?? this.total,
        answers: answers ?? this.answers,
        currentIndex: currentIndex ?? this.currentIndex,
        startedAt: startedAt,
        finishedAt: finishedAt ?? this.finishedAt,
        timeTakenSeconds: timeTakenSeconds ?? this.timeTakenSeconds,
        status: status ?? this.status,
        notified: notified ?? this.notified,
      );

  Map<String, dynamic> toMap() => {
        F.examId: examId,
        F.examTitle: examTitle,
        F.candidateId: candidateId,
        F.candidateName: candidateName,
        F.score: score,
        F.total: total,
        F.answers: answers,
        F.currentIndex: currentIndex,
        F.startedAt: Timestamp.fromDate(startedAt),
        F.finishedAt: finishedAt == null ? null : Timestamp.fromDate(finishedAt!),
        F.timeTakenSeconds: timeTakenSeconds,
        F.status: status,
        F.notified: notified,
      };

  factory Attempt.fromMap(Map<String, dynamic> m, String id) => Attempt(
        id: id,
        examId: m[F.examId] ?? '',
        examTitle: m[F.examTitle] ?? '',
        candidateId: m[F.candidateId] ?? '',
        candidateName: m[F.candidateName] ?? '',
        score: m[F.score] ?? 0,
        total: m[F.total] ?? 0,
        answers: List<int>.from(m[F.answers] ?? const []),
        currentIndex: m[F.currentIndex] ?? 0,
        startedAt: (m[F.startedAt] as Timestamp?)?.toDate() ?? DateTime.now(),
        finishedAt: (m[F.finishedAt] as Timestamp?)?.toDate(),
        timeTakenSeconds: m[F.timeTakenSeconds] ?? 0,
        status: m[F.status] ?? AttemptStatus.active,
        notified: m[F.notified] ?? false,
      );
}