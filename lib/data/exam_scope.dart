import '../models/question.dart';
import 'questions.dart';

/// Scope published in CSC Examination Advisory No. 02, s. 2026 (08 March 2026 CSE-PPT).
/// Recheck the latest advisory on csc.gov.ph before each exam cycle.
///
/// Topics kept in the bank but not listed in that scope, so they are not asked.
const Set<String> outOfScopeTopics = {
  'Philippine Laws',
  'Philippine Government',
  'Current Affairs & Civics',
  'Civil Service',
  'Anti-Red Tape',
  'Clerical Checking',
  'Office Procedures',
  'Blood Relations',
  'Directions',
  'Problem Solving',
};

/// Duplicates of another item, plus fi16, whose spelling is disputed.
const Set<String> retiredIds = {
  'en02', 'en05', 'en10', 'en11', 'en12', 'en13', 'en15', 'en20',
  'fi04', 'fi07', 'fi08', 'fi09', 'fi11', 'fi13', 'fi16', 'xan036',
};

bool isInScope(Question q) => !outOfScopeTopics.contains(q.topic) && !retiredIds.contains(q.id);

/// Questions the app may ask. [questionBank] keeps everything so past answers still display.
final List<Question> activeQuestions = List.unmodifiable(questionBank.where(isInScope));
