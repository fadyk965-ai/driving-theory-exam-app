import '../constants.dart';

class Question {
  final String id;
  final String text;
  final List<String> options;
  final int correctIndex;
  final int order;

  const Question({
    this.id = '',
    required this.text,
    required this.options,
    required this.correctIndex,
    required this.order,
  });

  Map<String, dynamic> toMap() => {
        F.text: text,
        F.options: options,
        F.correctIndex: correctIndex,
        F.order: order,
      };

  factory Question.fromMap(Map<String, dynamic> m, String id) => Question(
        id: id,
        text: m[F.text] ?? '',
        options: List<String>.from(m[F.options] ?? const []),
        correctIndex: m[F.correctIndex] ?? 0,
        order: m[F.order] ?? 0,
      );
}
