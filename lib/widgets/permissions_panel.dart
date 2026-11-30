import 'package:flutter/material.dart';

import '../services/native.dart';
import '../theme.dart';

/// Lists the Android permissions PADAYON needs, with a button to grant each.
class PermissionsPanel extends StatelessWidget {
  const PermissionsPanel({super.key, required this.status});
  final NativeStatus status;

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      _PermissionTile(
        icon: Icons.layers_rounded,
        title: 'Display over other apps',
        body: 'Required. Lets the quiz appear right after you unlock your phone.',
        granted: status.overlay,
        required: true,
        onGrant: NativeBridge.requestOverlay,
      ),
      const SizedBox(height: 10),
      _PermissionTile(
        icon: Icons.notifications_active_rounded,
        title: 'Notifications',
        body: 'Android requires a small notification while the reviewer is running.',
        granted: status.notifications,
        onGrant: NativeBridge.requestNotifications,
      ),
      const SizedBox(height: 10),
      _PermissionTile(
        icon: Icons.battery_charging_full_rounded,
        title: 'Unrestricted battery',
        body: 'Stops your phone from closing PADAYON in the background.',
        granted: status.battery,
        onGrant: NativeBridge.requestBattery,
      ),
    ]);
  }
}

class _PermissionTile extends StatelessWidget {
  const _PermissionTile({
    required this.icon,
    required this.title,
    required this.body,
    required this.granted,
    required this.onGrant,
    this.required = false,
  });

  final IconData icon;
  final String title, body;
  final bool granted, required;
  final Future<void> Function() onGrant;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          CircleAvatar(
            backgroundColor: granted ? Brand.correct.withValues(alpha: .15) : context.palette.tint,
            child: Icon(granted ? Icons.check_rounded : icon, color: granted ? Brand.correct : context.palette.accent),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(
                  child: Text(title,
                      style: TextStyle(fontWeight: FontWeight.w800, color: context.palette.ink)),
                ),
                if (required && !granted) ...[
                  const SizedBox(width: 6),
                  const Text('REQUIRED',
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Brand.wrong)),
                ],
              ]),
              const SizedBox(height: 2),
              Text(body, style: TextStyle(fontSize: 13, color: context.palette.muted)),
            ]),
          ),
          const SizedBox(width: 8),
          granted
              ? const Text('Allowed', style: TextStyle(color: Brand.correct, fontWeight: FontWeight.w700))
              : OutlinedButton(onPressed: onGrant, child: const Text('Allow')),
        ]),
      ),
    );
  }
}
