import 'package:flutter/material.dart';
import 'state.dart';
import 'theme.dart';
import 'visit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await app.initialize();
  runApp(const OutOfTheLoopApp());
}

class OutOfTheLoopApp extends StatelessWidget {
  const OutOfTheLoopApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'OutOfTheLoop',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const VisitPage(),
      );
}
