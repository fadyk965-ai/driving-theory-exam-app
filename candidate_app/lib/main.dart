import 'package:flutter/material.dart';

import 'features/auth/auth_screen.dart';
import 'features/f1_categories/category_browsing_screen.dart';
import 'features/f2_exam_start/exam_start_screen.dart';
import 'services/auth_service.dart';
import 'services/services.dart';

void main() {
  // يشغل المرشح عبر مسار موحّد للفئات ثم الامتحانات والتنفيذ.
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Driving Theory Candidate',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6750A4)),
      ),
      // تعزل الجلسة المرشّحة عن باقي التدفقات وتمنع فتح الامتحان قبل المصادقة.
      home: StreamBuilder<AppUser?>(
        stream: Services.auth.authState(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.data == null) {
            // تبقي خدمة auth البث الحي؛ لا حاجة لتحديث يدوي بعد اكتمال الدخول.
            return CandidateAuthScreen(onAuthenticated: () {});
          }
          return const _CandidateShell();
        },
      ),
    );
  }
}

// يحافظ على اختيار الفئة وينقلها إلى F2 ليظل تدفق البيانات متسقاً دون فقدها.
class _CandidateShell extends StatefulWidget {
  const _CandidateShell();

  @override
  State<_CandidateShell> createState() => _CandidateShellState();
}

class _CandidateShellState extends State<_CandidateShell> {
  int _index = 0;
  String? _selectedCategoryId;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: IndexedStack(
          index: _index,
          children: [
            CategoryBrowsingScreen(
              onCategorySelected: (category) {
                // يحفظ هوية الفئة المختارة قبل الانتقال إلى الامتحانات ويزيل حالة قديمة.
                setState(() {
                  _selectedCategoryId = category.id;
                  // ينتقل تلقائياً إلى الامتحانات بعد اختيار الفئة لإكمال التدفق F1 → F2.
                  _index = 1;
                });
              },
            ),
            ExamStartScreen(
              key: ValueKey(_selectedCategoryId),
              initialCategoryId: _selectedCategoryId,
              onExamSelected: (_) {
                // لا يعدّل الاختيار هنا حتى يبقى الامتحان وسياقه مرئيين في F2/F3.
              },
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.small(
          // يسجل خروج المرشح عبر خدمة الجلسة ويعيد البث إلى شاشة المصادقة.
          onPressed: () => Services.auth.logout(),
          tooltip: 'تسجيل الخروج',
          child: const Icon(Icons.logout_rounded),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (index) {
            setState(() => _index = index);
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.category_outlined),
              selectedIcon: Icon(Icons.category_rounded),
              label: 'الفئات',
            ),
            NavigationDestination(
              icon: Icon(Icons.play_lesson_outlined),
              selectedIcon: Icon(Icons.play_lesson_rounded),
              label: 'الامتحانات',
            ),
          ],
        ),
      ),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  // This widget is the home page of your application. It is stateful, meaning
  // that it has a State object (defined below) that contains fields that affect
  // how it looks.

  // This class is the configuration for the state. It holds the values (in this
  // case the title) provided by the parent (in this case the App widget) and
  // used by the build method of the State. Fields in a Widget subclass are
  // always marked "final".

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  int _counter = 0;

  void _incrementCounter() {
    setState(() {
      // This call to setState tells the Flutter framework that something has
      // changed in this State, which causes it to rerun the build method below
      // so that the display can reflect the updated values. If we changed
      // _counter without calling setState(), then the build method would not be
      // called again, and so nothing would appear to happen.
      _counter++;
    });
  }

  @override
  Widget build(BuildContext context) {
    // This method is rerun every time setState is called, for instance as done
    // by the _incrementCounter method above.
    //
    // The Flutter framework has been optimized to make rerunning build methods
    // fast, so that you can just rebuild anything that needs updating rather
    // than having to individually change instances of widgets.
    return Scaffold(
      appBar: AppBar(
        // TRY THIS: Try changing the color here to a specific color (to
        // Colors.amber, perhaps?) and trigger a hot reload to see the AppBar
        // change color while the other colors stay the same.
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        // Here we take the value from the MyHomePage object that was created by
        // the App.build method, and use it to set our appbar title.
        title: Text(widget.title),
      ),
      body: Center(
        // Center is a layout widget. It takes a single child and positions it
        // in the middle of the parent.
        child: Column(
          // Column is also a layout widget. It takes a list of children and
          // arranges them vertically. By default, it sizes itself to fit its
          // children horizontally, and tries to be as tall as its parent.
          //
          // Column has various properties to control how it sizes itself and
          // how it positions its children. Here we use mainAxisAlignment to
          // center the children vertically; the main axis here is the vertical
          // axis because Columns are vertical (the cross axis would be
          // horizontal).
          //
          // TRY THIS: Invoke "debug painting" (choose the "Toggle Debug Paint"
          // action in the IDE, or press "p" in the console), to see the
          // wireframe for each widget.
          mainAxisAlignment: .center,
          children: [
            const Text('You have pushed the button this many times:'),
            Text(
              '$_counter',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _incrementCounter,
        tooltip: 'Increment',
        child: const Icon(Icons.add),
      ),
    );
  }
}
