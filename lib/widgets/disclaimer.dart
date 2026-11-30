import 'package:flutter/material.dart';

import '../theme.dart';

const String disclaimerFull =
    'These are practice questions, not actual Civil Service Exam questions. '
    'Real CSE questions are confidential and cannot be leaked, so these may not '
    'accurately match the real exam and may contain errors. Please verify with '
    'official CSC sources.';

const String disclaimerShort =
    'Practice only — not actual CSE questions, which are confidential. May contain errors.';

/// Full warning box. [onDark] is for the green onboarding background.
class DisclaimerCard extends StatelessWidget {
  const DisclaimerCard({super.key, this.onDark = false});
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: onDark ? Brand.cream12 : p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: onDark ? Brand.honey : Brand.wrong),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, color: onDark ? Brand.honey : Brand.wrong, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              disclaimerFull,
              style: TextStyle(color: onDark ? Brand.cream : p.body, fontSize: 13, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}

/// One-line reminder shown with each question.
class DisclaimerNote extends StatelessWidget {
  const DisclaimerNote({super.key, this.onDark = false});
  final bool onDark;

  @override
  Widget build(BuildContext context) => Text(
        disclaimerShort,
        textAlign: TextAlign.center,
        style: TextStyle(color: onDark ? Brand.cream70 : context.palette.muted, fontSize: 11),
      );
}
