import 'dart:math';

import '../data/exam_scope.dart';
import '../data/questions.dart';
import '../models/question.dart';
import 'storage.dart';

/// Picks the next question for the user's exam and chosen categories,
/// avoiding the most recently seen ones.
class QuizEngine {
  QuizEngine(this.storage);
  final Storage storage;
  final _rng = Random();

  List<Question> pool({Category? only, bool mistakesOnly = false}) {
    final exam = storage.exam;
    final cats = only != null ? {only} : storage.enabledCategories;
    final mistakes = mistakesOnly ? storage.mistakeIds : null;
    // Past mistakes stay reviewable even if a topic is no longer asked.
    return (mistakesOnly ? questionBank : activeQuestions)
        .where((q) => q.fitsExam(exam) && cats.contains(q.category))
        .where((q) => mistakes == null || mistakes.contains(q.id))
        .toList();
  }

  Question? next({Category? only, bool mistakesOnly = false, String? excludeId}) {
    var candidates = pool(only: only, mistakesOnly: mistakesOnly);
    if (candidates.isEmpty) return null;

    final recent = storage.recentIds;
    // Avoid recent repeats, but never so strictly that we run out.
    final keep = (candidates.length * 0.7).floor();
    final avoid = recent.take(keep).toSet()..addAll([?excludeId]);
    final fresh = candidates.where((q) => !avoid.contains(q.id)).toList();
    if (fresh.isNotEmpty) {
      candidates = fresh;
    } else if (excludeId != null && candidates.length > 1) {
      candidates = candidates.where((q) => q.id != excludeId).toList();
    }
    return candidates[_rng.nextInt(candidates.length)];
  }
}
