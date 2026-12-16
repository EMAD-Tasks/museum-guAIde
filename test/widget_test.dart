import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:out_of_the_loop/main.dart';
import 'package:out_of_the_loop/state.dart';

void main() {
  setUp(() {
    app.resetForTest();
  });

  testWidgets('Visitor sees only approved works and no public curator tab', (tester) async {
    await tester.pumpWidget(const OutOfTheLoopApp());
    await tester.pumpAndSettle();

    expect(find.text('Museo Civico'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    // Le due opere approvate sono visibili
    expect(find.text('Canestra di frutta'), findsOneWidget);
    expect(find.text('Ritratto di giovane donna'), findsOneWidget);

    // Le opere non approvate non compaiono al visitatore
    expect(find.text('Vaso a figure nere'), findsNothing);
    expect(find.text('Paesaggio con rovine'), findsNothing);
  });

  testWidgets('Language switcher updates artwork card text', (tester) async {
    await tester.pumpWidget(const OutOfTheLoopApp());
    await tester.pumpAndSettle();

    expect(find.textContaining('Una semplice canestra di frutta'), findsOneWidget);

    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();

    expect(find.textContaining('A simple basket of fruit'), findsOneWidget);
  });

  testWidgets('Curator access requires login and allows approving works', (tester) async {
    await tester.pumpWidget(const OutOfTheLoopApp());
    await tester.pumpAndSettle();

    // Tap icona discreta nell'header per area curatori
    await tester.tap(find.byTooltip('Area curatori'));
    await tester.pumpAndSettle();

    // Mostra la schermata di login e NON direttamente il pannello curatore
    expect(find.text('Accesso riservato'), findsOneWidget);
    expect(find.text('Pannello curatore'), findsNothing);

    // Accesso demo
    final demoBtn = find.text('Accedi in modalità demo');
    await tester.ensureVisible(demoBtn);
    await tester.tap(demoBtn);
    await tester.pumpAndSettle();

    expect(find.text('Pannello curatore'), findsOneWidget);
    expect(find.text('2/4'), findsOneWidget);

    // Scorri fino a "Vaso a figure nere" e genera + approva scheda
    await tester.scrollUntilVisible(find.text('Vaso a figure nere'), 200);
    await tester.pumpAndSettle();

    final generateButtons = find.widgetWithText(OutlinedButton, 'Genera scheda');
    expect(generateButtons, findsWidgets);
    await tester.tap(generateButtons.first);
    await tester.pumpAndSettle();

    // Dopo la generazione compare il pulsante Approva sulla prima opera generata
    final approveButtons = find.widgetWithText(FilledButton, 'Approva');
    expect(approveButtons, findsWidgets);
    await tester.ensureVisible(approveButtons.first);
    await tester.tap(approveButtons.first);
    await tester.pumpAndSettle();

    // Torna su e verifica il contatore aggiornato 3/4
    await tester.scrollUntilVisible(find.text('3/4'), -200);
    await tester.pumpAndSettle();
    expect(find.text('3/4'), findsOneWidget);

    // Logout riporta alla schermata di login
    await tester.tap(find.byTooltip('Esci dall\'area curatore'));
    await tester.pumpAndSettle();
    expect(find.text('Accesso riservato'), findsOneWidget);
  });

  testWidgets('Visitor question is recorded for curator', (tester) async {
    await tester.pumpWidget(const OutOfTheLoopApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Canestra di frutta'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Chiedi all\'assistente'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Che tecnica è stata usata?'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Modalità demo'), findsOneWidget);
    expect(app.questions.length, 1);
    expect(app.questions.first.work, 'Canestra di frutta');
  });
}
