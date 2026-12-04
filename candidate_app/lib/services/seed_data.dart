import 'package:cloud_firestore/cloud_firestore.dart';
import '../constants.dart';
import '../models/category.dart';
import '../models/exam.dart';
import '../models/question.dart';
import 'auth_service.dart';
import 'firebase_auth_service.dart';
import 'firebase_exam_service.dart';

/// Run once from a temporary debug button: `await SeedData.run();`
/// Candidates: candidate1@test.com .. candidate3@test.com / Test1234
class SeedData {
  static Future<void> run() async {
    final auth = FirebaseAuthService();
    for (var i = 1; i <= 3; i++) {
      try {
        await auth.register(
            name: 'Candidate $i',
            email: 'candidate$i@test.com',
            password: 'Test1234');
      } on AuthFailure {
        // account already exists: fine, seed is re-runnable
      }
      await auth.logout();
    }

    final cat = await FirebaseFirestore.instance
        .collection(Col.categories)
        .add(Category(id: '', name: 'Road Signs', createdAt: DateTime.now())
            .toMap());

    final t = DateTime.now().add(const Duration(days: 1));
    await FirebaseExamService().createExam(
      Exam(
          title: 'Seed Mock Exam',
          categoryId: cat.id,
          date: DateTime(t.year, t.month, t.day, 10),
          durationMinutes: 15),
      _questions,
    );
  }

  static Question _q(String t, List<String> o) =>
      Question(text: t, options: o, correctIndex: 0, order: 0);

  // The correct answer is always the first option here (correctIndex 0).
  static final _questions = <Question>[
    _q('A red circle with a white bar means:', ['No entry', 'Stop', 'Give way', 'No parking']),
    _q('A triangle with a red border is a:', ['Warning sign', 'Command sign', 'Info sign', 'Parking sign']),
    _q('At an unmarked intersection, priority goes to:', ['Vehicle on the right', 'Vehicle on the left', 'Largest vehicle', 'Fastest vehicle']),
    _q('A solid white edge line means:', ['Do not cross', 'Parking allowed', 'Bus lane', 'Cycle lane']),
    _q('Dipped headlights are required:', ['At night / poor visibility', 'Only in rain', 'Never in cities', 'Only on highways']),
    _q('A safe following distance in good conditions is:', ['2 seconds', '0.5 seconds', '5 meters', 'Bumper to bumper']),
    _q('A blue circular sign usually gives:', ['A mandatory instruction', 'A warning', 'A prohibition', 'Distance info']),
    _q('You may overtake only when:', ['It is clear and legal', 'On a blind bend', 'At a crossing', 'On a hill crest']),
    _q('An ambulance with sirens approaches. You:', ['Give way safely', 'Speed up', 'Ignore it', 'Stop abruptly']),
    _q('Seat belts must be worn by:', ['All occupants', 'Driver only', 'Front passengers only', 'Nobody in town']),
  ];
}
