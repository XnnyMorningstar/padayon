import 'package:flutter/material.dart';

import '../models/question.dart';
import '../services/quiz_engine.dart';
import '../services/storage.dart';
import '../theme.dart';
import '../widgets/disclaimer.dart';
import '../widgets/quiz_card.dart';

/// In-app practice: endless questions with the explanation shown every time.
class PracticeScreen extends StatefulWidget {
  const PracticeScreen({
    super.key,
    required this.storage,
    this.category,
    this.mistakesOnly = false,
  });

  final Storage storage;
  final Category? category;
  final bool mistakesOnly;

  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen> {
  late final QuizEngine _engine = QuizEngine(widget.storage);
  Question? _q;
  int _round = 0;
  bool _answered = false;
  int _sessionRight = 0, _sessionTotal = 0;

  @override
  void initState() {
    super.initState();
    _next();
  }

  void _next() {
    setState(() {
      _q = _engine.next(only: widget.category, mistakesOnly: widget.mistakesOnly, excludeId: _q?.id);
      _answered = false;
      _round++;
    });
  }

  Future<void> _onAnswered(bool correct) async {
    await widget.storage.record(_q!, correct);
    if (!mounted) return;
    setState(() {
      _answered = true;
      _sessionTotal++;
      if (correct) _sessionRight++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.mistakesOnly
        ? 'Review mistakes'
        : widget.category?.label ?? 'Practice';
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Text('$_sessionRight / $_sessionTotal',
                  style: const TextStyle(fontWeight: FontWeight.w800, color: Brand.honey)),
            ),
          ),
        ],
      ),
      body: _q == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  widget.mistakesOnly
                      ? 'No mistakes to review. Galing! 🎉'
                      : 'No questions available for this selection.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            )
          : ListView(
              padding: EdgeInsets.fromLTRB(20, 20, 20, 32 + MediaQuery.paddingOf(context).bottom),
              children: [
                QuizCard(
                  key: ValueKey(_round),
                  question: _q!,
                  explainWhenCorrect: true,
                  onAnswered: _onAnswered,
                ),
                const SizedBox(height: 20),
                if (_answered) FilledButton(onPressed: _next, child: const Text('Next question')),
                const SizedBox(height: 16),
                const DisclaimerNote(),
              ],
            ),
    );
  }
}
