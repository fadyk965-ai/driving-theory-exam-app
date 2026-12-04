# B1 Setup Guide

## 1. Introduction

This repository contains the backend foundation for the Real-Time Driving Theory Mock Exam App. It defines the shared Firestore structure, the data models, and the service layer used by both the Examiner and Candidate apps, so the whole team can build on the same contract.

## 2. Apps
```
flutter create examiner_app
flutter create candidate_app
dart pub global activate flutterfire_cli
cd examiner_app  && flutter pub add firebase_core firebase_auth cloud_firestore flutter_image_compress image_picker && flutterfire configure
cd ../candidate_app && flutter pub add firebase_core firebase_auth cloud_firestore && flutterfire configure
```
Commit both `lib/firebase_options.dart` files, then in each main.dart:
```dart
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MyApp());
}
```

## 3. Copy shared code into BOTH apps
Copy `lib/constants.dart`, `lib/models/`, `lib/services/` into each app, plus empty
`lib/screens/` and `lib/widgets/`. Candidate app can delete `firebase_category_service.dart`
(and the flutter_image_compress import) or keep the package installed.
The services/ folder must be identical in both apps (or move to a shared local package later).

## 4. Day 2: publish fakes
All `Services.*` flags are `false`. Frontend uses `Services.auth`, `Services.categories`,
`Services.exams`. B2 adds AttemptService / MonitorService fakes in the same pattern.
Fake test hooks: login password `wrong` -> error, register `used@test.com` -> error,
delete category `c1` -> "in use" error.

## 5. Rules + indexes
```
npm i -g firebase-tools && firebase login && firebase init firestore
# copy firebase/firestore.rules and firebase/firestore.indexes.json over the generated ones
firebase deploy --only firestore
```
Alternatively paste the rules in console -> Firestore -> Rules, and click the index link that
the first failing query prints in the debug console.

## 6. Seed
Temporarily call `await SeedData.run();` from a debug button once (after enabling Email/Password
and deploying rules). Candidates: candidate1..3@test.com / Test1234. Remove the button after.
Then flip `Services.real*` to `true` one at a time.
