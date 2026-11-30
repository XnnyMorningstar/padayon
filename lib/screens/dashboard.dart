import 'package:flutter/material.dart';

import '../data/questions.dart';
import '../models/answer_record.dart';
import '../models/question.dart';
import '../services/storage.dart';
import '../theme.dart';
import '../widgets/profile_avatar.dart';

enum _Tab { correct, review, history }

final Map<String, Question> _questionsById = {for (final q in questionBank) q.id: q};

/// One question summarised across all its attempts.
class _QuestionStats {
  _QuestionStats(this.question);
  final Question question;
  int right = 0, total = 0;
  DateTime? lastAnswered;
  bool lastCorrect = false;
}

/// Personal dashboard: profile header, overall stats, per-category accuracy,
/// and which questions were answered correctly or still need review.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.storage});
  final Storage storage;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  _Tab _tab = _Tab.correct;
  Category? _category; // null = all categories

  Storage get s => widget.storage;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final history = s.answerHistory
        .where((r) => _questionsById.containsKey(r.questionId))
        .toList(); // newest first

    // Fold attempts into per-question stats (history is newest first).
    final byQuestion = <String, _QuestionStats>{};
    for (final r in history) {
      final st = byQuestion.putIfAbsent(r.questionId, () => _QuestionStats(_questionsById[r.questionId]!));
      st.total++;
      if (r.correct) st.right++;
      if (st.lastAnswered == null) {
        st.lastAnswered = r.answeredAt;
        st.lastCorrect = r.correct;
      }
    }

    bool inCategory(Question q) => _category == null || q.category == _category;

    final mastered = byQuestion.values.where((st) => st.right > 0 && inCategory(st.question)).toList();
    final mistakes = s.mistakeIds;
    final toReview = mistakes
        .map((id) => byQuestion[id] ?? (_questionsById[id] == null ? null : _QuestionStats(_questionsById[id]!)))
        .whereType<_QuestionStats>()
        .where((st) => inCategory(st.question))
        .toList();
    final attempts = history.where((r) => inCategory(_questionsById[r.questionId]!)).toList();

    final accuracy = s.answered == 0 ? 0 : (s.correct * 100 / s.answered).round();

    return Scaffold(
      appBar: AppBar(title: const Text('My dashboard')),
      body: RefreshIndicator(
        onRefresh: () async {
          await s.reload();
          if (mounted) setState(() {});
        },
        child: ListView(
          padding: EdgeInsets.fromLTRB(16, 20, 16, 32 + MediaQuery.paddingOf(context).bottom),
          children: [
            _summary(accuracy, byQuestion.values.where((st) => st.right > 0).length),
            const SizedBox(height: 20),
            _sectionTitle('By category'),
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                child: Column(children: [
                  for (final c in Category.forExam(s.exam)) _categoryRow(c),
                ]),
              ),
            ),
            const SizedBox(height: 24),
            _sectionTitle('My questions'),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<_Tab>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: _Tab.correct, label: Text('Correct (${mastered.length})')),
                  ButtonSegment(value: _Tab.review, label: Text('Review (${toReview.length})')),
                  const ButtonSegment(value: _Tab.history, label: Text('History')),
                ],
                selected: {_tab},
                onSelectionChanged: (sel) => setState(() => _tab = sel.first),
              ),
            ),
            const SizedBox(height: 10),
            _categoryFilter(),
            const SizedBox(height: 10),
            ...switch (_tab) {
              _Tab.correct => mastered.isEmpty
                  ? [_empty(history.isEmpty
                      ? 'Answer a question to start building your dashboard.'
                      : 'No correct answers here yet. Padayon!')]
                  : [for (final st in mastered) _questionTile(st)],
              _Tab.review => toReview.isEmpty
                  ? [_empty('Nothing to review. Galing! 🎉')]
                  : [for (final st in toReview) _questionTile(st)],
              _Tab.history => attempts.isEmpty
                  ? [_empty('No answers recorded yet.')]
                  : [for (final r in attempts) _attemptTile(r)],
            },
            const SizedBox(height: 8),
            Text(
              'Tap a question to see the correct answer and explanation.',
              textAlign: TextAlign.center,
              style: TextStyle(color: p.faint, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summary(int accuracy, int masteredCount) {
    final name = s.displayName;
    return Container(
      decoration: BoxDecoration(gradient: Brand.background, borderRadius: BorderRadius.circular(20)),
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          ProfileAvatar(base64Image: s.avatarBase64, name: name, radius: 28),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name.isEmpty ? 'My progress' : name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Brand.cream, fontSize: 19, fontWeight: FontWeight.w900)),
              Text('CSC ${s.exam.label} • best streak ${s.bestStreak} 🔥',
                  style: const TextStyle(color: Brand.cream70, fontSize: 12)),
            ]),
          ),
        ]),
        const SizedBox(height: 18),
        Row(children: [
          _stat('${s.answered}', 'answered'),
          _stat('${s.correct}', 'correct'),
          _stat('$accuracy%', 'accuracy'),
          _stat('$masteredCount', 'mastered'),
        ]),
      ]),
    );
  }

  Widget _stat(String value, String label) => Expanded(
        child: Column(children: [
          Text(value, style: const TextStyle(color: Brand.honey, fontSize: 22, fontWeight: FontWeight.w900)),
          Text(label, style: const TextStyle(color: Brand.cream70, fontSize: 11)),
        ]),
      );

  Widget _sectionTitle(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(t,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: context.palette.ink)),
      );

  Widget _categoryRow(Category c) {
    final p = context.palette;
    final a = s.catAnswered(c), r = s.catCorrect(c);
    final pct = a == 0 ? null : r / a;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text(c.label,
                style: TextStyle(fontWeight: FontWeight.w700, color: p.ink, fontSize: 13)),
          ),
          Text(pct == null ? '—' : '$r/$a • ${(pct * 100).round()}%',
              style: TextStyle(color: p.muted, fontSize: 12)),
        ]),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: pct ?? 0,
            minHeight: 6,
            backgroundColor: p.tint,
            color: pct == null || pct >= .75 ? Brand.correct : (pct >= .5 ? Brand.honey : Brand.wrong),
          ),
        ),
      ]),
    );
  }

  Widget _categoryFilter() => SizedBox(
        height: 36,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            _filterChip(null, 'All categories'),
            for (final c in Category.forExam(s.exam)) _filterChip(c, c.label),
          ],
        ),
      );

  Widget _filterChip(Category? c, String label) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label, style: const TextStyle(fontSize: 12)),
          selected: _category == c,
          onSelected: (_) => setState(() => _category = c),
        ),
      );

  Widget _questionTile(_QuestionStats st) {
    final p = context.palette;
    final q = st.question;
    final good = st.right > 0 && _tab == _Tab.correct;
    final color = good ? Brand.correct : Brand.wrong;
    final detail = st.total == 0
        ? q.category.label
        : '${q.category.label} • ${st.right}/${st.total} correct';
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: () => _showQuestion(q, st),
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: .14),
          child: Icon(good ? Icons.check_rounded : Icons.refresh_rounded, color: color),
        ),
        title: Text(q.text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: p.ink, fontWeight: FontWeight.w700)),
        subtitle: Text(detail, style: TextStyle(color: p.muted, fontSize: 12)),
        trailing: st.lastAnswered == null
            ? null
            : Text(_date(st.lastAnswered!), style: TextStyle(color: p.faint, fontSize: 11)),
      ),
    );
  }

  Widget _attemptTile(AnswerRecord r) {
    final p = context.palette;
    final q = _questionsById[r.questionId]!;
    final color = r.correct ? Brand.correct : Brand.wrong;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: () => _showQuestion(q, null),
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: .14),
          child: Icon(r.correct ? Icons.check_rounded : Icons.close_rounded, color: color),
        ),
        title: Text(q.text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: p.ink, fontWeight: FontWeight.w700)),
        subtitle: Text('${q.category.label} • ${r.correct ? 'Correct' : 'Wrong'}',
            style: TextStyle(color: color, fontSize: 12)),
        trailing: Text(_date(r.answeredAt), style: TextStyle(color: p.faint, fontSize: 11)),
      ),
    );
  }

  Widget _empty(String text) => Padding(
        padding: const EdgeInsets.all(28),
        child: Text(text, textAlign: TextAlign.center, style: TextStyle(color: context.palette.muted)),
      );

  void _showQuestion(Question q, _QuestionStats? st) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) {
        final p = ctx.palette;
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: .7,
          maxChildSize: .95,
          builder: (ctx, controller) => ListView(
            controller: controller,
            padding: EdgeInsets.fromLTRB(20, 0, 20, 32 + MediaQuery.paddingOf(ctx).bottom),
            children: [
              Wrap(spacing: 8, runSpacing: 8, children: [
                _pill(q.category.label, Brand.honey, Brand.forestDeep),
                _pill(q.topic, p.tint, p.accent),
              ]),
              const SizedBox(height: 14),
              Text(q.text,
                  style: TextStyle(color: p.ink, fontSize: 18, height: 1.4, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              for (var i = 0; i < q.choices.length; i++)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: i == q.answer ? Brand.correct.withValues(alpha: .15) : p.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: i == q.answer ? Brand.correct : p.outline,
                      width: i == q.answer ? 2 : 1,
                    ),
                  ),
                  child: Row(children: [
                    Expanded(child: Text(q.choices[i], style: TextStyle(color: p.ink, fontSize: 15))),
                    if (i == q.answer) const Icon(Icons.check_circle, color: Brand.correct),
                  ]),
                ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: p.tint,
                  borderRadius: BorderRadius.circular(14),
                  border: const Border(left: BorderSide(color: Brand.honey, width: 5)),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Why', style: TextStyle(fontWeight: FontWeight.w900, color: p.ink)),
                  const SizedBox(height: 6),
                  Text(q.explanation, style: TextStyle(color: p.body, fontSize: 15, height: 1.45)),
                ]),
              ),
              if (st != null && st.total > 0) ...[
                const SizedBox(height: 14),
                Text(
                  'You got this right ${st.right} of ${st.total} time${st.total == 1 ? '' : 's'}.',
                  style: TextStyle(color: p.muted, fontSize: 13),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _pill(String label, Color bg, Color fg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
        child: Text(label, style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w800)),
      );

  String _date(DateTime date) {
    final now = DateTime.now();
    if (now.year == date.year && now.month == date.month && now.day == date.day) {
      return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    }
    return '${date.month}/${date.day}';
  }
}
