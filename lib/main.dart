import 'package:flutter/material.dart';
import 'curator.dart';
import 'theme.dart';
import 'visit.dart';

void main() => runApp(const OutOfTheLoopApp());

class OutOfTheLoopApp extends StatelessWidget {
  const OutOfTheLoopApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'OutOfTheLoop',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const Shell(),
      );
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
        body: IndexedStack(index: tab, children: const [VisitPage(), CuratorPage()]),
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (i) => setState(() => tab = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.museum_outlined), label: 'Visita'),
            NavigationDestination(icon: Icon(Icons.edit_note), label: 'Curatore'),
          ],
        ),
      );
}
