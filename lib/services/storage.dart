import 'dart:convert';

import 'package:flutter/material.dart' show ThemeMode, ValueNotifier;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/answer_record.dart';
import '../models/question.dart';

/// Settings + progress, stored with shared_preferences.
///
/// The unlock quiz runs in a separate Flutter engine, so always call [reload]
/// before reading if the other side may have written in the meantime.
class Storage {
  Storage._(this._p);
  final SharedPreferences _p;

  static Future<Storage> open() async =>
      Storage._(await SharedPreferences.getInstance());

  Future<void> reload() => _p.reload();

  /// Bumped whenever the profile or appearance changes, so the app can rebuild
  /// its theme and any screen showing the name/photo.
  final ValueNotifier<int> changes = ValueNotifier(0);
  void _changed() => changes.value++;

  // ── Profile ── (keys start with `profile_` so a progress reset keeps them)
  String get displayName => _p.getString('profile_name') ?? '';
  Future<void> setDisplayName(String v) async {
    await _p.setString('profile_name', v.trim());
    _changed();
  }

  /// Profile photo as base64-encoded JPEG/PNG bytes, or null.
  String? get avatarBase64 => _p.getString('profile_avatar');
  Future<void> setAvatarBase64(String? v) async {
    v == null ? await _p.remove('profile_avatar') : await _p.setString('profile_avatar', v);
    _changed();
  }

  // ── Appearance ── (keys start with `pref_`)
  ThemeMode get themeMode => switch (_p.getString('pref_theme')) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
  Future<void> setThemeMode(ThemeMode m) async {
    await _p.setString('pref_theme', m.name);
    _changed();
  }

  bool get largeText => _p.getBool('pref_large_text') ?? false;
  Future<void> setLargeText(bool v) async {
    await _p.setBool('pref_large_text', v);
    _changed();
  }

  // ── Setup ──
  bool get onboarded => _p.getBool('onboarded') ?? false;
  Future<void> setOnboarded(bool v) => _p.setBool('onboarded', v);

  ExamLevel get exam => _p.getString('exam') == 'sub'
      ? ExamLevel.subProfessional
      : ExamLevel.professional;
  Future<void> setExam(ExamLevel e) =>
      _p.setString('exam', e == ExamLevel.subProfessional ? 'sub' : 'pro');

  /// Categories the user wants to be quizzed on (defaults to all for their exam).
  Set<Category> get enabledCategories {
    final saved = _p.getStringList('categories_${exam.name}');
    final all = Category.forExam(exam);
    if (saved == null) return all.toSet();
    return all.where((c) => saved.contains(c.name)).toSet();
  }

  Future<void> setCategoryEnabled(Category c, bool on) {
    final set = enabledCategories;
    on ? set.add(c) : set.remove(c);
    return _p.setStringList(
      'categories_${exam.name}',
      set.map((c) => c.name).toList(),
    );
  }

  // ── Progress ──
  int get answered => _p.getInt('answered') ?? 0;
  int get correct => _p.getInt('correct') ?? 0;
  int get streak => _p.getInt('streak') ?? 0;
  int get bestStreak => _p.getInt('best_streak') ?? 0;
  int catAnswered(Category c) => _p.getInt('a_${c.name}') ?? 0;
  int catCorrect(Category c) => _p.getInt('c_${c.name}') ?? 0;

  List<String> get recentIds => _p.getStringList('recent') ?? const [];
  Set<String> get mistakeIds =>
      (_p.getStringList('mistakes') ?? const []).toSet();

  /// Individual attempts, newest first, so the dashboard can show the actual questions.
  List<AnswerRecord> get answerHistory {
    final saved = _p.getStringList('answer_history') ?? const [];
    return saved
        .map((value) {
          try {
            return AnswerRecord.fromJson(
              jsonDecode(value) as Map<String, dynamic>,
            );
          } catch (_) {
            return null;
          }
        })
        .whereType<AnswerRecord>()
        .toList();
  }

  /// Today's count, for the "x answered today" line.
  int get answeredToday => _p.getString('today_key') == _todayKey()
      ? (_p.getInt('today_count') ?? 0)
      : 0;

  Future<void> record(Question q, bool isCorrect) async {
    await _p.reload();
    await _p.setInt('answered', answered + 1);
    await _p.setInt('a_${q.category.name}', catAnswered(q.category) + 1);
    if (isCorrect) {
      await _p.setInt('correct', correct + 1);
      await _p.setInt('c_${q.category.name}', catCorrect(q.category) + 1);
      final s = streak + 1;
      await _p.setInt('streak', s);
      if (s > bestStreak) await _p.setInt('best_streak', s);
    } else {
      await _p.setInt('streak', 0);
    }

    final mistakes = mistakeIds;
    isCorrect ? mistakes.remove(q.id) : mistakes.add(q.id);
    await _p.setStringList('mistakes', mistakes.toList());

    final recent = [q.id, ...recentIds.where((id) => id != q.id)];
    await _p.setStringList('recent', recent.take(40).toList());

    final history = [
      AnswerRecord(
        questionId: q.id,
        correct: isCorrect,
        answeredAt: DateTime.now(),
      ),
      ...answerHistory,
    ];
    await _p.setStringList(
      'answer_history',
      history.take(200).map((record) => jsonEncode(record.toJson())).toList(),
    );

    final key = _todayKey();
    final today = _p.getString('today_key') == key
        ? (_p.getInt('today_count') ?? 0)
        : 0;
    await _p.setString('today_key', key);
    await _p.setInt('today_count', today + 1);
  }

  Future<void> resetProgress() async {
    for (final k in _p.getKeys().toList()) {
      if (k == 'onboarded' ||
          k == 'exam' ||
          k.startsWith('categories_') ||
          k.startsWith('profile_') ||
          k.startsWith('pref_')) {
        continue;
      }
      await _p.remove(k);
    }
  }

  static String _todayKey() {
    final n = DateTime.now();
    return '${n.year}-${n.month}-${n.day}';
  }
}
