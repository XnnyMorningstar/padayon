import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/question.dart';
import '../services/native.dart';
import '../services/quiz_engine.dart';
import '../services/storage.dart';
import '../theme.dart';
import '../widgets/disclaimer.dart';
import '../widgets/quiz_card.dart';

/// The app that runs inside QuizActivity (Dart entrypoint `quizMain`).
class UnlockQuizApp extends StatelessWidget {
  const UnlockQuizApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'PADAYON Quiz',
        theme: buildTheme(),
        home: const UnlockQuizScreen(),
      );
}

class UnlockQuizScreen extends StatefulWidget {
  const UnlockQuizScreen({super.key});

  @override
  State<UnlockQuizScreen> createState() => _UnlockQuizScreenState();
}

enum _Phase { loading, asking, correct, wrong, timedOut, empty }

class _UnlockQuizScreenState extends State<UnlockQuizScreen> {
  Storage? _storage;
  Question? _q;
  _Phase _phase = _Phase.loading;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = await Storage.open();
    await s.reload();
    final q = QuizEngine(s).next();
    if (!mounted) return;
    setState(() {
      _storage = s;
      _q = q;
      _phase = q == null ? _Phase.empty : _Phase.asking;
    });
  }

  Future<void> _onAnswered(bool correct) async {
    HapticFeedback.mediumImpact();
    await _storage!.record(_q!, correct);
    // Right or wrong, the card shows a tip; the user taps Continue when done reading.
    if (!mounted) return;
    setState(() => _phase = correct ? _Phase.correct : _Phase.wrong);
  }

  Future<void> _onTimedOut() async {
    HapticFeedback.mediumImpact();
    await _storage!.record(_q!, false);
    if (!mounted) return;
    setState(() => _phase = _Phase.timedOut);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false, // back button can't dodge the question; use "Skip" instead
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(gradient: Brand.background),
          child: SafeArea(
            child: switch (_phase) {
              _Phase.loading => const Center(child: CircularProgressIndicator(color: Brand.honey)),
              _Phase.empty => _emptyState(),
              _ => _quiz(),
            },
          ),
        ),
      ),
    );
  }

  Widget _quiz() {
    final s = _storage!;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 8, 0),
        child: Row(children: [
          const PadayonLogo(size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('PADAYON',
                  style: TextStyle(
                      color: Brand.cream, fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: 1)),
              Text('${s.exam.label} • Streak ${s.streak} 🔥',
                  style: const TextStyle(color: Brand.cream70, fontSize: 12)),
            ]),
          ),
        ]),
      ),
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: QuizCard(
            key: ValueKey(_q!.id),
            question: _q!,
            dark: true,
            grid: true,
            greeting: _greeting(s),
            explainWhenCorrect: true,
            onAnswered: _onAnswered,
            onTimedOut: _onTimedOut,
          ),
        ),
      ),
      const Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 10),
        child: DisclaimerNote(onDark: true),
      ),
      AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: switch (_phase) {
          _Phase.correct => Padding(
              key: const ValueKey('ok'),
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: FilledButton.icon(
                onPressed: NativeBridge.closeQuiz,
                style: FilledButton.styleFrom(backgroundColor: Brand.correct),
                icon: const Icon(Icons.lock_open_rounded),
                label: const Text('Tama! Padayon — continue'),
              ),
            ),
          _Phase.wrong => Padding(
              key: const ValueKey('wrong'),
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: FilledButton.icon(
                onPressed: NativeBridge.closeQuiz,
                icon: const Icon(Icons.lock_open_rounded),
                label: const Text('Got it — continue to my phone'),
              ),
            ),
          _Phase.timedOut => Padding(
              key: const ValueKey('timedOut'),
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: FilledButton.icon(
                onPressed: NativeBridge.closeQuiz,
                icon: const Icon(Icons.timer_off_rounded),
                label: const Text("Time's up — continue to my phone"),
              ),
            ),
          // Busy? Skipping just closes the quiz. Nothing is recorded,
          // so it never counts as wrong or breaks the streak.
          _Phase.asking => Padding(
              key: const ValueKey('skip'),
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: NativeBridge.closeQuiz,
                    icon: const Icon(Icons.skip_next_rounded),
                    label: const Text('Skip this question'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Brand.cream,
                      side: const BorderSide(color: Brand.cream38),
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'In a hurry? Skipping won\'t affect your score or streak.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Brand.cream54, fontSize: 11),
                ),
              ]),
            ),
          _ => const SizedBox.shrink(),
        },
      ),
    ]);
  }

  String _greeting(Storage s) {
    final name = s.displayName.trim();
    return name.isEmpty ? 'Hi there!' : 'Hi, ${name.split(RegExp(r'\s+')).first}!';
  }

  Widget _emptyState() => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const PadayonLogo(size: 96),
            const SizedBox(height: 20),
            const Text('No categories selected.\nOpen PADAYON to choose what to review.',
                textAlign: TextAlign.center, style: TextStyle(color: Brand.cream, fontSize: 16)),
            const SizedBox(height: 20),
            FilledButton(onPressed: NativeBridge.closeQuiz, child: const Text('Continue')),
          ]),
        ),
      );
}
