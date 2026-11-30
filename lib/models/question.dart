/// Which CSC exam a question is meant for.
enum ExamLevel {
  professional('Professional'),
  subProfessional('Sub-Professional');

  const ExamLevel(this.label);
  final String label;
}

/// Question tag: professional only, sub-professional only, or useful for both.
enum Level { pro, sub, both }

enum Category {
  analytical(
    'Analytical & Cognitive',
    'Word analogy, logic, assumptions and conclusions, data interpretation',
  ),
  verbalEnglish(
    'Verbal Ability – English',
    'Word meaning, grammar, paragraph organization, reading',
  ),
  verbalFilipino(
    'Verbal Ability – Filipino',
    'Balarila, talasalitaan, sawikain, pag-unawa',
  ),
  numerical(
    'Numerical Ability',
    'Basic operations, number sequence, word problems',
  ),
  generalInfo(
    'General Information',
    'Constitution, RA 6713, peace & human rights, environment',
  ),
  clerical(
    'Clerical Operations',
    'Filing and spelling',
  );

  const Category(this.label, this.description);
  final String label;
  final String description;

  /// Categories that belong to each exam, in display order.
  static List<Category> forExam(ExamLevel exam) => switch (exam) {
        ExamLevel.professional => const [
            analytical,
            verbalEnglish,
            verbalFilipino,
            numerical,
            generalInfo,
          ],
        ExamLevel.subProfessional => const [
            clerical,
            verbalEnglish,
            verbalFilipino,
            numerical,
            generalInfo,
          ],
      };
}

class Question {
  const Question({
    required this.id,
    required this.level,
    required this.category,
    required this.topic,
    required this.text,
    required this.choices,
    required this.answer,
    required this.explanation,
  });

  final String id;
  final Level level;
  final Category category;

  /// Sub-topic shown as a chip, e.g. "1987 Constitution", "Syllogism".
  final String topic;
  final String text;
  final List<String> choices;

  /// Index into [choices] of the correct answer.
  final int answer;
  final String explanation;

  bool fitsExam(ExamLevel exam) =>
      level == Level.both ||
      (exam == ExamLevel.professional && level == Level.pro) ||
      (exam == ExamLevel.subProfessional && level == Level.sub);
}
