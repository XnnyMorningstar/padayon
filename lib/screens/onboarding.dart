import 'package:flutter/material.dart';

import '../models/question.dart';
import '../services/native.dart';
import '../services/storage.dart';
import '../theme.dart';
import '../widgets/disclaimer.dart';
import '../widgets/permissions_panel.dart';
import '../widgets/photo_picker.dart';
import '../widgets/profile_avatar.dart';

/// First-run flow: personalize (name, photo, theme) → ask to become the user's CSC
/// Reviewer → pick exam → grant permissions.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.storage,
    required this.onDone,
  });
  final Storage storage;
  final VoidCallback onDone;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with WidgetsBindingObserver {
  int _step = 0;
  ExamLevel _exam = ExamLevel.professional;
  NativeStatus _status = const NativeStatus();
  late final TextEditingController _name = TextEditingController(
    text: widget.storage.displayName,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _name.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refresh(); // back from a Settings screen
    }
  }

  Future<void> _refresh() async {
    final s = await NativeBridge.status();
    if (mounted) setState(() => _status = s);
  }

  Future<void> _finish({required bool enable}) async {
    if (_name.text.trim().isNotEmpty) {
      await widget.storage.setDisplayName(_name.text);
    }
    await widget.storage.setExam(_exam);
    await widget.storage.setOnboarded(true);
    await NativeBridge.setEnabled(enable);
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    // Back goes to the previous step instead of closing the app.
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _step > 0) setState(() => _step--);
      },
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(gradient: Brand.background),
          child: SafeArea(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: switch (_step) {
                0 => _personalize(),
                1 => _consent(),
                2 => _examPicker(),
                _ => _permissions(),
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _personalize() {
    final s = widget.storage;
    return ListView(
      key: const ValueKey(0),
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
      children: [
        const Center(child: PadayonLogo(size: 64)),
        const SizedBox(height: 18),
        const Text(
          "Mabuhay! Let's set up your profile",
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Brand.cream,
            fontSize: 24,
            fontWeight: FontWeight.w900,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'You can change these anytime in Profile & settings.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Brand.cream70),
        ),
        const SizedBox(height: 28),
        Center(
          child: GestureDetector(
            onTap: () async {
              if (await pickProfilePhoto(context, s) && mounted) {
                setState(() {});
              }
            },
            child: Stack(
              children: [
                ValueListenableBuilder(
                  valueListenable: _name,
                  builder: (_, v, _) => ProfileAvatar(
                    base64Image: s.avatarBase64,
                    name: v.text,
                    radius: 52,
                  ),
                ),
                const Positioned(
                  right: 0,
                  bottom: 0,
                  child: CircleAvatar(
                    radius: 18,
                    backgroundColor: Brand.honey,
                    child: Icon(
                      Icons.photo_camera_rounded,
                      size: 19,
                      color: Brand.forestDeep,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Tap to add a photo (optional)',
          textAlign: TextAlign.center,
          style: TextStyle(color: Brand.cream60, fontSize: 12),
        ),
        const SizedBox(height: 24),
        const Text(
          'What should we call you?',
          style: TextStyle(
            color: Brand.cream,
            fontWeight: FontWeight.w800,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _name,
          maxLength: 40,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          style: const TextStyle(color: Brand.cream, fontSize: 17),
          cursorColor: Brand.honey,
          decoration: InputDecoration(
            hintText: 'e.g. Juan Dela Cruz',
            hintStyle: const TextStyle(color: Brand.cream38),
            counterStyle: const TextStyle(color: Brand.cream38),
            filled: true,
            fillColor: Brand.cream.withValues(alpha: .08),
            prefixIcon: const Icon(Icons.badge_rounded, color: Brand.honey),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Brand.cream24),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Brand.honey, width: 2),
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Theme',
          style: TextStyle(
            color: Brand.cream,
            fontWeight: FontWeight.w800,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _themeOption(
                ThemeMode.system,
                Icons.brightness_auto_rounded,
                'System',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _themeOption(
                ThemeMode.light,
                Icons.light_mode_rounded,
                'Light',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _themeOption(
                ThemeMode.dark,
                Icons.dark_mode_rounded,
                'Dark',
              ),
            ),
          ],
        ),
        const SizedBox(height: 28),
        ValueListenableBuilder(
          valueListenable: _name,
          builder: (_, v, _) {
            final name = v.text.trim();
            return FilledButton(
              onPressed: name.isEmpty
                  ? null
                  : () async {
                      FocusScope.of(context).unfocus();
                      await s.setDisplayName(name);
                      setState(() => _step = 1);
                    },
              child: Text(
                name.isEmpty
                    ? 'Enter your name to continue'
                    : 'Continue as ${name.split(RegExp(r'\s+')).first}',
              ),
            );
          },
        ),
        TextButton(
          onPressed: () {
            FocusScope.of(context).unfocus();
            setState(() => _step = 1);
          },
          child: const Text(
            'Skip for now',
            style: TextStyle(color: Brand.cream70),
          ),
        ),
      ],
    );
  }

  Widget _themeOption(ThemeMode mode, IconData icon, String label) {
    final selected = widget.storage.themeMode == mode;
    return Material(
      color: selected ? Brand.honey : Brand.cream.withValues(alpha: .08),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: selected ? Brand.honey : Brand.cream24),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () async {
          await widget.storage.setThemeMode(mode);
          if (mounted) setState(() {});
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            children: [
              Icon(icon, color: selected ? Brand.forestDeep : Brand.cream),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  color: selected ? Brand.forestDeep : Brand.cream,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _consent() => ListView(
    key: const ValueKey(1),
    padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
    children: [
      const Center(child: PadayonLogo(size: 150)),
      const SizedBox(height: 28),
      const Text(
        'May PADAYON be your\nCSC Reviewer?',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Brand.cream,
          fontSize: 26,
          fontWeight: FontWeight.w900,
          height: 1.2,
        ),
      ),
      const SizedBox(height: 10),
      const Text(
        acronym,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Brand.cream60,
          fontSize: 12,
          fontStyle: FontStyle.italic,
        ),
      ),
      const SizedBox(height: 28),
      _bullet(
        Icons.lock_open_rounded,
        'Every time you unlock your phone, one Civil Service Exam question appears.',
      ),
      _bullet(
        Icons.check_circle_rounded,
        'Answer right → you get a quick tip, then tap to unlock.',
      ),
      _bullet(
        Icons.lightbulb_rounded,
        'Answer wrong → it still unlocks, but first shows the correct answer and why.',
      ),
      _bullet(
        Icons.tune_rounded,
        'You can pause it or change categories anytime.',
      ),
      const SizedBox(height: 6),
      const DisclaimerCard(onDark: true),
      const SizedBox(height: 24),
      FilledButton(
        onPressed: () => setState(() => _step = 2),
        child: const Text('Yes, be my CSC Reviewer'),
      ),
      const SizedBox(height: 8),
      TextButton(
        onPressed: () => _finish(enable: false),
        child: const Text(
          'Not now — just let me practice',
          style: TextStyle(color: Brand.cream70),
        ),
      ),
    ],
  );

  Widget _bullet(IconData icon, String text) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Brand.honey, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: Brand.cream,
              fontSize: 15,
              height: 1.35,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _examPicker() => ListView(
    key: const ValueKey(2),
    padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
    children: [
      const Text(
        'Which exam are you taking?',
        style: TextStyle(
          color: Brand.cream,
          fontSize: 24,
          fontWeight: FontWeight.w900,
        ),
      ),
      const SizedBox(height: 6),
      const Text(
        'Questions are tailored to your level. You can switch later.',
        style: TextStyle(color: Brand.cream70),
      ),
      const SizedBox(height: 24),
      for (final e in ExamLevel.values) ...[
        _examCard(e),
        const SizedBox(height: 14),
      ],
      const SizedBox(height: 10),
      FilledButton(
        onPressed: () => setState(() => _step = 3),
        child: const Text('Next'),
      ),
    ],
  );

  Widget _examCard(ExamLevel e) {
    final selected = _exam == e;
    final blurb = e == ExamLevel.professional
        ? 'For first and second level positions. Includes analytical & cognitive skills.'
        : 'For clerical and custodial positions. Emphasizes filing, alphabetizing, and clerical operations.';
    return Material(
      color: selected ? Brand.cream : Brand.cream.withValues(alpha: .08),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: selected ? Brand.honey : Brand.cream24,
          width: selected ? 3 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => setState(() => _exam = e),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      e.label,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: selected ? Brand.forestDeep : Brand.cream,
                      ),
                    ),
                  ),
                  Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: selected ? Brand.forest : Brand.cream54,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                blurb,
                style: TextStyle(
                  color: selected ? const Color(0xFF5E6B58) : Brand.cream70,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final c in Category.forExam(e))
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? const Color(0xFFE9E3D0)
                            : Brand.cream12,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        c.label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: selected ? Brand.forest : Brand.cream70,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _permissions() => ListView(
    key: const ValueKey(3),
    padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
    children: [
      const Text(
        'Last step: permissions',
        style: TextStyle(
          color: Brand.cream,
          fontSize: 24,
          fontWeight: FontWeight.w900,
        ),
      ),
      const SizedBox(height: 6),
      const Text(
        'Android needs your OK before an app can show a screen when you unlock your phone.',
        style: TextStyle(color: Brand.cream70),
      ),
      const SizedBox(height: 20),
      PermissionsPanel(status: _status),
      const SizedBox(height: 24),
      FilledButton(
        onPressed: _status.overlay ? () => _finish(enable: true) : null,
        child: const Text('Start reviewing — Padayon!'),
      ),
      if (!_status.overlay)
        const Padding(
          padding: EdgeInsets.only(top: 10),
          child: Text(
            'Allow "Display over other apps" to continue.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Brand.cream60, fontSize: 13),
          ),
        ),
      TextButton(
        onPressed: () => _finish(enable: false),
        child: const Text(
          'Skip for now',
          style: TextStyle(color: Brand.cream70),
        ),
      ),
    ],
  );
}
