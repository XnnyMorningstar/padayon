import 'package:flutter/material.dart';

import '../services/storage.dart';
import '../theme.dart';
import '../widgets/photo_picker.dart';
import '../widgets/profile_avatar.dart';
import 'dashboard.dart';

/// Profile photo, display name, and appearance settings.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.storage});
  final Storage storage;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Storage get s => widget.storage;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final name = s.displayName;
    return Scaffold(
      appBar: AppBar(title: const Text('Profile & settings')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 24, 16, 32 + MediaQuery.paddingOf(context).bottom),
        children: [
          Center(
            child: Stack(children: [
              GestureDetector(
                onTap: _changePhoto,
                child: ProfileAvatar(base64Image: s.avatarBase64, name: name, radius: 56),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: Material(
                  color: Brand.honey,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: _changePhoto,
                    child: const Padding(
                      padding: EdgeInsets.all(8),
                      child: Icon(Icons.photo_camera_rounded, size: 20, color: Brand.forestDeep),
                    ),
                  ),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 14),
          Text(
            name.isEmpty ? 'Add your name' : name,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: p.ink),
          ),
          Text(
            'CSC ${s.exam.label} reviewee',
            textAlign: TextAlign.center,
            style: TextStyle(color: p.muted, fontSize: 13),
          ),
          const SizedBox(height: 24),
          _section('Profile'),
          Card(
            child: Column(children: [
              ListTile(
                leading: Icon(Icons.badge_rounded, color: p.accent),
                title: const Text('Name'),
                subtitle: Text(name.isEmpty ? 'Not set' : name),
                trailing: const Icon(Icons.edit_rounded),
                onTap: _editName,
              ),
              const Divider(height: 1),
              ListTile(
                leading: Icon(Icons.account_circle_rounded, color: p.accent),
                title: const Text('Profile picture'),
                subtitle: Text(s.avatarBase64 == null ? 'Not set' : 'Tap to change'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: _changePhoto,
              ),
              const Divider(height: 1),
              ListTile(
                leading: Icon(Icons.insights_rounded, color: p.accent),
                title: const Text('My dashboard'),
                subtitle: const Text('Questions you got right and ones to review'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => DashboardScreen(storage: s)),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 20),
          _section('Appearance'),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Theme', style: TextStyle(fontWeight: FontWeight.w800, color: p.ink)),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        icon: Icon(Icons.brightness_auto_rounded),
                        label: Text('System'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        icon: Icon(Icons.light_mode_rounded),
                        label: Text('Light'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        icon: Icon(Icons.dark_mode_rounded),
                        label: Text('Dark'),
                      ),
                    ],
                    selected: {s.themeMode},
                    onSelectionChanged: (sel) async {
                      await s.setThemeMode(sel.first);
                      if (mounted) setState(() {});
                    },
                  ),
                ),
                const SizedBox(height: 6),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Larger text'),
                  subtitle: const Text('Easier reading for questions and explanations'),
                  value: s.largeText,
                  onChanged: (v) async {
                    await s.setLargeText(v);
                    if (mounted) setState(() {});
                  },
                ),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Your profile and settings are stored only on this phone.',
            textAlign: TextAlign.center,
            style: TextStyle(color: p.faint, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _section(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(t,
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: context.palette.ink)),
      );

  Future<void> _editName() async {
    final controller = TextEditingController(text: s.displayName);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Your name'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 40,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'e.g. Juan Dela Cruz'),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result != null) {
      await s.setDisplayName(result);
      if (mounted) setState(() {});
    }
  }

  Future<void> _changePhoto() async {
    if (await pickProfilePhoto(context, s) && mounted) setState(() {});
  }
}
