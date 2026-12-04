import 'attempt_service.dart'; 
import 'auth_service.dart';
import 'category_service.dart';
import 'exam_service.dart';
import 'fake_attempt_service.dart'; 
import 'fake_auth_service.dart';
import 'fake_category_service.dart';
import 'fake_exam_service.dart';
import 'fake_monitor_service.dart'; 
import 'firebase_attempt_service.dart'; 
import 'firebase_auth_service.dart';
import 'firebase_category_service.dart';
import 'firebase_exam_service.dart';
import 'firebase_monitor_service.dart'; 
import 'monitor_service.dart';


class Services {
  static const bool realAuth = false;
  static const bool realCategories = false;
  static const bool realExams = false;
  static const bool realAttempts = false;
  static const bool realMonitor = false; 

  static final AuthService auth =
      realAuth ? FirebaseAuthService() : FakeAuthService();
  static final CategoryService categories =
      realCategories ? FirebaseCategoryService() : FakeCategoryService();
  static final ExamService exams =
      realExams ? FirebaseExamService() : FakeExamService();

  
  static final AttemptService attempts =
      realAttempts ? FirebaseAttemptService() : FakeAttemptService();
  static final MonitorService monitor =
      realMonitor ? FirebaseMonitorService() : FakeMonitorService();
}