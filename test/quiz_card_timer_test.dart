import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padayon/models/question.dart';
import 'package:padayon/theme.dart';
import 'package:padayon/widgets/quiz_card.dart';

void main() {
  const sampleQuestion = Question(
    id: 'test-timer-1',
    level: Level.both,
    category: Category.generalInfo,
    topic: 'Geography',
    text: 'What is the capital of the Philippines?',
    choices: ['Cebu', 'Manila', 'Davao', 'Iloilo'],
    answer: 1,
    explanation: 'Manila is the capital city of the Philippines.',
  );

  Widget wrap(Widget child) => MaterialApp(
        theme: buildTheme(),
        home: Scaffold(body: SingleChildScrollView(child: child)),
      );

  testWidgets('starts a 1-minute countdown and highlights correct answer on timeout', (tester) async {
    bool? answeredResult;
    var timedOutCalled = false;

    await tester.pumpWidget(wrap(
      QuizCard(
        question: sampleQuestion,
        onAnswered: (ok) => answeredResult = ok,
        onTimedOut: () => timedOutCalled = true,
      ),
    ));

    expect(find.text('1:00'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsNothing);

    await tester.pump(const Duration(seconds: 1));
    expect(find.text('0:59'), findsOneWidget);

    await tester.pump(const Duration(seconds: 59));
    expect(find.text("Time's up!"), findsOneWidget);
    expect(find.text("Time's up! Correct answer: Manila"), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(find.byIcon(Icons.cancel), findsNothing);
    expect(timedOutCalled, isTrue);
    expect(answeredResult, isNull);

    // Tapping a choice after timeout does nothing.
    await tester.tap(find.text('Cebu'));
    await tester.pump();
    expect(answeredResult, isNull);
    expect(find.byIcon(Icons.cancel), findsNothing);
  });

  testWidgets('grid layout highlights correct answer and falls back to onAnswered(false) on timeout',
      (tester) async {
    bool? answeredResult;

    await tester.pumpWidget(wrap(
      QuizCard(
        question: sampleQuestion,
        dark: true,
        grid: true,
        greeting: 'Hi, Alex!',
        explainWhenCorrect: true,
        onAnswered: (ok) => answeredResult = ok,
      ),
    ));

    expect(find.text('1:00'), findsOneWidget);
    await tester.pump(const Duration(seconds: 60));

    expect(find.text("Time's up!"), findsOneWidget);
    expect(find.text("Time's up! Correct answer: Manila"), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(answeredResult, isFalse);
  });

  testWidgets('answering before 1 minute stops the timer', (tester) async {
    bool? answeredResult;
    var timedOutCalled = false;

    await tester.pumpWidget(wrap(
      QuizCard(
        question: sampleQuestion,
        onAnswered: (ok) => answeredResult = ok,
        onTimedOut: () => timedOutCalled = true,
      ),
    ));

    await tester.pump(const Duration(seconds: 10));
    expect(find.text('0:50'), findsOneWidget);

    await tester.tap(find.text('Manila'));
    await tester.pump();
    expect(answeredResult, isTrue);

    await tester.pump(const Duration(seconds: 60));
    expect(timedOutCalled, isFalse);
    expect(find.text("Time's up!"), findsNothing);
    expect(find.text('0:50'), findsOneWidget);
  });
}
