import 'package:flutter_test/flutter_test.dart';
import 'package:padayon/data/exam_scope.dart';
import 'package:padayon/data/questions.dart';
import 'package:padayon/models/question.dart';

void main() {
  test('question ids are unique', () {
    final ids = questionBank.map((q) => q.id).toList();
    expect(ids.toSet().length, ids.length);
  });

  test('every question is well-formed', () {
    for (final q in questionBank) {
      expect(q.choices.length, inInclusiveRange(2, 5), reason: q.id);
      expect(q.answer, inInclusiveRange(0, q.choices.length - 1), reason: q.id);
      expect(q.choices.toSet().length, q.choices.length, reason: '${q.id} has duplicate choices');
      expect(q.explanation.trim(), isNotEmpty, reason: q.id);
    }
  });

  test('every category of each exam has at least 8 questions', () {
    for (final exam in ExamLevel.values) {
      for (final c in Category.forExam(exam)) {
        final n = activeQuestions.where((q) => q.category == c && q.fitsExam(exam)).length;
        expect(n, greaterThanOrEqualTo(8), reason: '${exam.label} / ${c.label} has $n');
      }
    }
  });
}
