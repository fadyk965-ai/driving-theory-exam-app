
class Col {
  static const users = 'users';
  static const categories = 'categories';
  static const exams = 'exams';
  static const questions = 'questions'; // subcollection of exams/{id}
  static const attempts = 'attempts';
}

class F {
  // users/{uid}
  static const name = 'name';
  static const email = 'email';
  static const role = 'role';
  static const createdAt = 'createdAt';
  // categories/{id}
  static const imageBase64 = 'imageBase64';
  // exams/{id}
  static const title = 'title';
  static const categoryId = 'categoryId';
  static const date = 'date'; // Timestamp
  static const durationMinutes = 'durationMinutes';
  static const questionCount = 'questionCount';
  static const activeCandidates = 'activeCandidates'; // List<String> of uids
  static const showFinalScore = 'showFinalScore'; 
  // exams/{id}/questions/{id}
  static const text = 'text';
  static const options = 'options';
  static const correctIndex = 'correctIndex';
  static const order = 'order';
  // attempts/{examId}_{uid}
  static const examId = 'examId';
  static const examTitle = 'examTitle'; 
  static const candidateId = 'candidateId';
  static const candidateName = 'candidateName'; 
  static const score = 'score';
  static const total = 'total';
  static const answers = 'answers';
  static const currentIndex = 'currentIndex'; 
  static const startedAt = 'startedAt';
  static const finishedAt = 'finishedAt';
  static const timeTakenSeconds = 'timeTakenSeconds'; 
  static const status = 'status'; 
  static const notified = 'notified'; 
}

/// Allowed values of attempts/{id}.status
class AttemptStatus {
  static const active = 'active'; 
  static const finished = 'finished'; 
  static const timeout = 'timeout'; 
  static const left = 'left'; 

  static const ended = [finished, timeout, left];
}