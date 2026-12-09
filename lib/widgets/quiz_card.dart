import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/question.dart';
import '../theme.dart';

/// One multiple-choice question. Shuffles choices, runs a countdown timer
/// (1 minute by default), locks after the first tap or when time runs out,
/// marks right/wrong (highlighting the correct answer on timeout), and
/// (when appropriate) shows the explanation.
class QuizCard extends StatefulWidget {
  const QuizCard({
    super.key,
    required this.question,
    required this.onAnswered,
    this.onTimedOut,
    this.timeLimit = const Duration(minutes: 1),
    this.dark = false,
    this.explainWhenCorrect = false,
    this.grid = false,
    this.greeting,
  });

  final Question question;
  final ValueChanged<bool> onAnswered;

  /// Called when [timeLimit] expires before the user answers.
  /// When omitted, [onAnswered] is called with `false`.
  final VoidCallback? onTimedOut;

  /// Per-question countdown duration. Defaults to 1 minute; pass `null` to disable.
  final Duration? timeLimit;

  /// Cream-on-forest styling for the unlock screen.
  final bool dark;

  /// Practice mode shows the explanation even for correct answers.
  final bool explainWhenCorrect;

  /// Unlock-screen layout: the question in a large box, answers in a 2×2 grid.
  final bool grid;

  /// Shown at the top-left of the question box in grid layout, e.g. "Hi, Ana!".
  final String? greeting;

  @override
  State<QuizCard> createState() => _QuizCardState();
}

class _QuizCardState extends State<QuizCard> {
  late List<int> _order;
  int? _picked; // index into question.choices
  bool _timedOut = false;
  Timer? _timer;
  int _secondsLeft = 0;

  Question get q => widget.question;
  bool get _finished => _picked != null || _timedOut;
  bool get _isCorrect => _picked == q.answer;
  int get _totalSeconds => widget.timeLimit?.inSeconds ?? 0;

  @override
  void initState() {
    super.initState();
    _initQuestion();
  }

  @override
  void didUpdateWidget(covariant QuizCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.question.id != widget.question.id ||
        oldWidget.timeLimit != widget.timeLimit) {
      _timer?.cancel();
      _initQuestion();
    }
  }

  void _initQuestion() {
    _order = List.generate(q.choices.length, (i) => i)..shuffle(Random());
    _picked = null;
    _timedOut = false;
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    final total = _totalSeconds;
    _secondsLeft = total;
    if (widget.timeLimit == null) return;
    if (total <= 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_finished) _expire();
      });
      return;
    }
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _finished) {
        timer.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        timer.cancel();
        _expire();
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  void _expire() {
    if (_finished) return;
    setState(() {
      _secondsLeft = 0;
      _timedOut = true;
    });
    if (widget.onTimedOut != null) {
      widget.onTimedOut!();
    } else {
      widget.onAnswered(false);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _pick(int i) {
    if (_finished) return;
    _timer?.cancel();
    setState(() => _picked = i);
    widget.onAnswered(i == q.answer);
  }

  @override
  Widget build(BuildContext context) {
    final fg = widget.dark ? Brand.cream : context.palette.ink;
    const letters = ['A', 'B', 'C', 'D', 'E'];

    if (widget.grid) return _gridLayout(fg, letters);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Wrap(spacing: 8, runSpacing: 8, children: [
                _Chip(q.category.label, widget.dark),
                _Chip(q.topic, widget.dark, subtle: true),
              ]),
            ),
            if (widget.timeLimit != null) ...[
              const SizedBox(width: 8),
              _timerBadge(context),
            ],
          ],
        ),
        if (widget.timeLimit != null) ...[
          const SizedBox(height: 10),
          _timerBar(context),
        ],
        const SizedBox(height: 16),
        Text(
          q.text,
          style: TextStyle(color: fg, fontSize: 19, height: 1.4, fontWeight: FontWeight.w700),
        ),
        Align(alignment: Alignment.centerLeft, child: _sourceLink()),
        const SizedBox(height: 20),
        for (var n = 0; n < _order.length; n++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _ChoiceTile(
              letter: letters[n],
              text: q.choices[_order[n]],
              state: _stateFor(_order[n]),
              dark: widget.dark,
              onTap: () => _pick(_order[n]),
            ),
          ),
        if (_finished && (!_isCorrect || widget.explainWhenCorrect)) ...[
          const SizedBox(height: 6),
          _Explanation(
            correct: _isCorrect,
            timedOut: _timedOut,
            answer: q.choices[q.answer],
            text: q.explanation,
          ),
        ],
      ],
    );
  }

  Widget _gridLayout(Color fg, List<String> letters) {
    final p = context.palette;
    final tiles = [
      for (var n = 0; n < _order.length; n++)
        _ChoiceTile(
          letter: letters[n],
          text: q.choices[_order[n]],
          state: _stateFor(_order[n]),
          dark: widget.dark,
          compact: true,
          onTap: () => _pick(_order[n]),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Question box.
        Container(
          constraints: const BoxConstraints(minHeight: 210),
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
          decoration: BoxDecoration(
            color: widget.dark ? Brand.cream.withValues(alpha: .08) : p.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: widget.dark ? Brand.cream30 : p.outline, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.greeting != null || widget.timeLimit != null) ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    if (widget.greeting != null)
                      Expanded(
                        child: Text(
                          widget.greeting!,
                          style: TextStyle(
                            color: widget.dark ? Brand.honey : p.accent,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                      )
                    else
                      const Spacer(),
                    if (widget.timeLimit != null) _timerBadge(context),
                  ],
                ),
                if (widget.timeLimit != null) ...[
                  const SizedBox(height: 8),
                  _timerBar(context),
                ],
                const SizedBox(height: 10),
              ],
              Wrap(spacing: 8, runSpacing: 8, children: [
                _Chip(q.category.label, widget.dark),
                _Chip(q.topic, widget.dark, subtle: true),
              ]),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: Text(
                  q.text,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: fg, fontSize: 19, height: 1.4, fontWeight: FontWeight.w700),
                ),
              ),
              Align(alignment: Alignment.center, child: _sourceLink()),
            ],
          ),
        ),
        // Answers, two per row; both tiles in a row share the taller height.
        for (var r = 0; r < tiles.length; r += 2)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: tiles[r]),
                  const SizedBox(width: 12),
                  Expanded(child: r + 1 < tiles.length ? tiles[r + 1] : const SizedBox()),
                ],
              ),
            ),
          ),
        if (_finished && (!_isCorrect || widget.explainWhenCorrect)) ...[
          const SizedBox(height: 14),
          _Explanation(
            correct: _isCorrect,
            timedOut: _timedOut,
            answer: q.choices[q.answer],
            text: q.explanation,
          ),
        ],
      ],
    );
  }

  Widget _sourceLink() {
    final color = widget.dark ? Brand.honey : context.palette.accent;
    final query = '"${q.text}" ${q.topic} source';
    final uri = Uri.https('www.google.com', '/search', {'q': query});

    return TextButton.icon(
      onPressed: () async {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      },
      icon: const Icon(Icons.open_in_new_rounded, size: 16),
      label: const Text('Find sources'),
      style: TextButton.styleFrom(
        foregroundColor: color,
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      ),
    );
  }

  Widget _timerBadge(BuildContext context) {
    final p = context.palette;
    final urgent = !_finished && _secondsLeft <= 10;
    final Color color;
    if (_timedOut || urgent) {
      color = Brand.wrong;
    } else if (_finished) {
      color = _isCorrect ? Brand.correct : (widget.dark ? Brand.cream70 : p.muted);
    } else {
      color = widget.dark ? Brand.honey : p.accent;
    }

    final label = _timedOut ? "Time's up!" : _formatTime(_secondsLeft);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: widget.dark ? .2 : .14),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color.withValues(alpha: .55)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _timedOut ? Icons.timer_off_rounded : Icons.timer_outlined,
            size: 15,
            color: color,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  Widget _timerBar(BuildContext context) {
    final p = context.palette;
    final total = _totalSeconds;
    final value = total <= 0 ? 0.0 : (_secondsLeft / total).clamp(0.0, 1.0);
    final urgent = !_finished && _secondsLeft <= 10;
    final color = (_timedOut || urgent)
        ? Brand.wrong
        : (_finished && _isCorrect
            ? Brand.correct
            : (widget.dark ? Brand.honey : p.accent));
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: LinearProgressIndicator(
        value: value,
        minHeight: 5,
        backgroundColor: widget.dark ? Brand.cream12 : p.tint,
        color: color,
      ),
    );
  }

  static String _formatTime(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  _ChoiceState _stateFor(int i) {
    if (!_finished) return _ChoiceState.idle;
    if (i == q.answer) return _ChoiceState.correct;
    if (i == _picked) return _ChoiceState.wrong;
    return _ChoiceState.dimmed;
  }
}

enum _ChoiceState { idle, correct, wrong, dimmed }

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.letter,
    required this.text,
    required this.state,
    required this.dark,
    required this.onTap,
    this.compact = false,
  });

  final String letter, text;
  final _ChoiceState state;
  final bool dark;
  final VoidCallback onTap;

  /// Grid cell: letter on top, centered text below.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final base = dark ? Brand.cream.withValues(alpha: .08) : p.surface;
    final border = dark ? Brand.cream24 : p.outline;
    final (bg, edge, icon) = switch (state) {
      _ChoiceState.correct => (Brand.correct.withValues(alpha: .18), Brand.correct, Icons.check_circle),
      _ChoiceState.wrong => (Brand.wrong.withValues(alpha: .18), Brand.wrong, Icons.cancel),
      _ => (base, border, null),
    };
    final fg = dark ? Brand.cream : p.ink;
    final badge = CircleAvatar(
      radius: 15,
      backgroundColor: state == _ChoiceState.idle ? Brand.honey : edge,
      child: Text(letter,
          style: const TextStyle(color: Brand.forestDeep, fontWeight: FontWeight.w900, fontSize: 13)),
    );

    final content = compact
        ? Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 14),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(children: [badge, const Spacer(), if (icon != null) Icon(icon, color: edge, size: 22)]),
                const SizedBox(height: 6),
                Text(
                  text,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: fg, fontSize: 15, height: 1.25, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          )
        : Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(children: [
              badge,
              const SizedBox(width: 12),
              Expanded(
                child: Text(text, style: TextStyle(color: fg, fontSize: 16, height: 1.3)),
              ),
              if (icon != null) Icon(icon, color: edge),
            ]),
          );

    return Opacity(
      opacity: state == _ChoiceState.dimmed ? .5 : 1,
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: edge, width: state == _ChoiceState.idle ? 1 : 2),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: state == _ChoiceState.idle ? onTap : null,
          child: content,
        ),
      ),
    );
  }
}

class _Explanation extends StatelessWidget {
  const _Explanation({
    required this.correct,
    required this.timedOut,
    required this.answer,
    required this.text,
  });
  final bool correct, timedOut;
  final String answer, text;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final accent = correct ? Brand.correct : (timedOut ? Brand.wrong : Brand.honey);
    final heading = correct
        ? 'Tama! 💡 Tip:'
        : timedOut
            ? "Time's up! Correct answer: $answer"
            : 'Correct answer: $answer';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border(left: BorderSide(color: accent, width: 5)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
          heading,
          style: TextStyle(fontWeight: FontWeight.w900, color: p.ink, fontSize: 16),
        ),
        const SizedBox(height: 8),
        Text(text, style: TextStyle(color: p.body, fontSize: 15, height: 1.45)),
      ]),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.label, this.dark, {this.subtle = false});
  final String label;
  final bool dark, subtle;

  @override
  Widget build(BuildContext context) {
    final bg = subtle
        ? (dark ? Brand.cream12 : context.palette.tint)
        : Brand.honey;
    final fg = subtle ? (dark ? Brand.cream70 : context.palette.accent) : Brand.forestDeep;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
      child: Text(label,
          style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: .2)),
    );
  }
}
