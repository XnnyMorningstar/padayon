import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/exam_scope.dart';
import '../models/question.dart';
import '../services/native.dart';
import '../services/storage.dart';
import '../theme.dart';
import '../widgets/disclaimer.dart';
import '../widgets/permissions_panel.dart';
import 'practice.dart';
import 'dashboard.dart';
import 'profile.dart';
import '../widgets/profile_avatar.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.storage});
  final Storage storage;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  NativeStatus _status = const NativeStatus();
  DateTime? _lastBack;
  Storage get s => widget.storage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  /// Re-read progress (the unlock quiz writes from another engine) and permission state.
  Future<void> _refresh() async {
    await s.reload();
    final st = await NativeBridge.status();
    if (mounted) setState(() => _status = st);
  }

  Future<void> _toggle(bool on) async {
    if (on && !_status.overlay) {
      await NativeBridge.requestOverlay();
      return; // they'll come back from Settings and flip it again
    }
    await NativeBridge.setEnabled(on);
    await _refresh();
  }

  void _onBack(bool didPop) {
    if (didPop) return;
    final now = DateTime.now();
    if (_lastBack != null &&
        now.difference(_lastBack!) < const Duration(seconds: 2)) {
      SystemNavigator.pop();
      return;
    }
    _lastBack = now;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Press back again to exit'),
          duration: Duration(seconds: 2),
        ),
      );
  }

  Future<void> _open(Widget page) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final accuracy = s.answered == 0
        ? 0
        : (s.correct * 100 / s.answered).round();

    // Root screen: a stray Back press shouldn't close the app.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) => _onBack(didPop),
      child: Scaffold(
        body: RefreshIndicator(
          onRefresh: _refresh,
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _header(accuracy)),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  16,
                  16,
                  32 + MediaQuery.paddingOf(context).bottom,
                ),
                sliver: SliverList.list(
                  children: [
                    if (NativeBridge.supported &&
                        (!_status.overlay ||
                            !_status.battery ||
                            !_status.notifications)) ...[
                      _sectionTitle('Finish setup'),
                      PermissionsPanel(status: _status),
                      const SizedBox(height: 20),
                    ],
                    const DisclaimerCard(),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _actionCard(
                            Icons.play_arrow_rounded,
                            'Practice',
                            'Unlimited questions',
                            () => _open(PracticeScreen(storage: s)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _actionCard(
                            Icons.replay_rounded,
                            'Mistakes',
                            '${s.mistakeIds.length} to review',
                            () => _open(
                              PracticeScreen(storage: s, mistakesOnly: true),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (NativeBridge.supported) ...[
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: NativeBridge.previewQuiz,
                        icon: const Icon(Icons.phone_android_rounded),
                        label: const Text('Preview the unlock quiz'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    _sectionTitle('${s.exam.label} categories'),
                    Text(
                      'Unlock questions come only from the categories switched on.',
                      style: TextStyle(
                        color: context.palette.muted,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final c in Category.forExam(s.exam)) ...[
                      _categoryTile(c),
                      const SizedBox(height: 8),
                    ],
                    const SizedBox(height: 16),
                    _sectionTitle('Progress'),
                    Card(
                      child: ListTile(
                        leading: Icon(
                          Icons.insights_rounded,
                          color: context.palette.accent,
                        ),
                        title: const Text('My dashboard'),
                        subtitle: const Text(
                          'See which questions you got right and what to review',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => _open(DashboardScreen(storage: s)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _sectionTitle('Settings'),
                    Card(
                      child: Column(
                        children: [
                          ListTile(
                            leading: Icon(
                              Icons.person_rounded,
                              color: context.palette.accent,
                            ),
                            title: const Text('Profile & appearance'),
                            subtitle: const Text(
                              'Name, photo, dark mode, text size',
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => _open(ProfileScreen(storage: s)),
                          ),
                          const Divider(height: 1),
                          ListTile(
                            leading: Icon(
                              Icons.school_rounded,
                              color: context.palette.accent,
                            ),
                            title: const Text('Exam level'),
                            subtitle: Text(s.exam.label),
                            trailing: const Icon(Icons.swap_horiz_rounded),
                            onTap: _switchExam,
                          ),
                          const Divider(height: 1),
                          ListTile(
                            leading: const Icon(
                              Icons.restart_alt_rounded,
                              color: Brand.wrong,
                            ),
                            title: const Text('Reset progress'),
                            onTap: _confirmReset,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      acronym,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: context.palette.faint,
                        fontSize: 11,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(int accuracy) => Container(
    decoration: const BoxDecoration(
      gradient: Brand.background,
      borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
    ),
    child: SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const PadayonLogo(size: 52),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'PADAYON',
                        style: TextStyle(
                          color: Brand.cream,
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.5,
                        ),
                      ),
                      Text(
                        s.displayName.isEmpty
                            ? 'CSC ${s.exam.label} Reviewer'
                            : 'Hi, ${s.displayName.split(' ').first}! • ${s.exam.label}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Brand.cream70,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => _open(ProfileScreen(storage: s)),
                  child: ProfileAvatar(
                    base64Image: s.avatarBase64,
                    name: s.displayName,
                    radius: 22,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (NativeBridge.supported) _unlockSwitch(),
            const SizedBox(height: 16),
            Row(
              children: [
                _stat('${s.answered}', 'answered'),
                _stat('$accuracy%', 'accuracy'),
                _stat('${s.streak}', 'streak 🔥'),
                _stat('${s.answeredToday}', 'today'),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  Widget _unlockSwitch() {
    final on = _status.enabled;
    final subtitle = !_status.overlay
        ? 'Needs "Display over other apps" permission'
        : on
        ? 'A question appears every time you unlock'
        : 'Paused — no quiz on unlock';
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
      decoration: BoxDecoration(
        color: Brand.cream.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: on ? Brand.honey : Brand.cream24),
      ),
      child: Row(
        children: [
          Icon(
            on ? Icons.lock_open_rounded : Icons.lock_outline_rounded,
            color: Brand.honey,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Quiz on unlock',
                  style: TextStyle(
                    color: Brand.cream,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(color: Brand.cream70, fontSize: 12),
                ),
              ],
            ),
          ),
          Switch(value: on, onChanged: _toggle),
        ],
      ),
    );
  }

  Widget _stat(String value, String label) => Expanded(
    child: Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Brand.honey,
            fontSize: 22,
            fontWeight: FontWeight.w900,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: Brand.cream70, fontSize: 11),
        ),
      ],
    ),
  );

  Widget _sectionTitle(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      t,
      style: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w900,
        color: context.palette.ink,
      ),
    ),
  );

  Widget _actionCard(
    IconData icon,
    String title,
    String sub,
    VoidCallback onTap,
  ) => Card(
    child: InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: Brand.honey,
              child: Icon(icon, color: Brand.forestDeep),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 16,
                color: context.palette.ink,
              ),
            ),
            Text(
              sub,
              style: TextStyle(color: context.palette.muted, fontSize: 12),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _categoryTile(Category c) {
    final enabled = s.enabledCategories.contains(c);
    final total = activeQuestions
        .where((q) => q.category == c && q.fitsExam(s.exam))
        .length;
    final a = s.catAnswered(c), r = s.catCorrect(c);
    final pct = a == 0 ? null : r / a;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _open(PracticeScreen(storage: s, category: c)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.label,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: context.palette.ink,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      c.description,
                      style: TextStyle(
                        color: context.palette.muted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: pct ?? 0,
                        minHeight: 6,
                        backgroundColor: context.palette.tint,
                        color: pct == null || pct >= .75
                            ? Brand.correct
                            : (pct >= .5 ? Brand.honey : Brand.wrong),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      pct == null
                          ? '$total questions • not started'
                          : '$total questions • $r/$a correct (${(pct * 100).round()}%)',
                      style: TextStyle(
                        fontSize: 11,
                        color: context.palette.faint,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: enabled,
                onChanged: (v) async {
                  await s.setCategoryEnabled(c, v);
                  setState(() {});
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _switchExam() async {
    final picked = await showModalBottomSheet<ExamLevel>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Exam level',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
              ),
            ),
            for (final e in ExamLevel.values)
              ListTile(
                title: Text(e.label),
                trailing: e == s.exam
                    ? Icon(Icons.check, color: context.palette.accent)
                    : null,
                onTap: () => Navigator.pop(ctx, e),
              ),
          ],
        ),
      ),
    );
    if (picked != null) {
      await s.setExam(picked);
      setState(() {});
    }
  }

  Future<void> _confirmReset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset progress?'),
        content: const Text(
          'This clears your scores, streaks, and mistake list. Settings are kept.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await s.resetProgress();
      setState(() {});
    }
  }
}
