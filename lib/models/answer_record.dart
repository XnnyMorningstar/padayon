class AnswerRecord {
  const AnswerRecord({
    required this.questionId,
    required this.correct,
    required this.answeredAt,
  });

  final String questionId;
  final bool correct;
  final DateTime answeredAt;

  factory AnswerRecord.fromJson(Map<String, dynamic> json) => AnswerRecord(
    questionId: json['questionId'] as String,
    correct: json['correct'] as bool,
    answeredAt: DateTime.fromMillisecondsSinceEpoch(json['answeredAt'] as int),
  );

  Map<String, dynamic> toJson() => {
    'questionId': questionId,
    'correct': correct,
    'answeredAt': answeredAt.millisecondsSinceEpoch,
  };
}
