# PADAYON — CSC Reviewer

**P**ersonalized **A**ssessment and **D**aily **A**cademic **Y**ield for **O**ngoing **N**ational-Civil service preparation.

Every time you unlock your phone, PADAYON shows one Civil Service Exam question.
- **Right answer:** the quiz closes and you're back on your phone.
- **Wrong answer:** you're still let through, but first you see the correct answer and why.

## Run it
```
flutter pub get
flutter run            # with an Android phone connected (USB debugging on)
flutter build apk      # build/app/outputs/flutter-apk/app-release.apk
```

## How the unlock quiz works (Android)
| Piece | File |
|---|---|
| Foreground service that listens for `ACTION_USER_PRESENT` (fires when you get past the lock screen) | `android/.../UnlockService.kt` |
| Full-screen quiz activity, runs the Dart entrypoint `quizMain()` | `android/.../QuizActivity.kt`, `lib/screens/unlock_quiz.dart` |
| Restarts the service after a reboot | `android/.../BootReceiver.kt` |
| Method channel for permissions and the on/off switch | `android/.../MainActivity.kt`, `lib/services/native.dart` |

Permissions it asks for: **Display over other apps** (required, so the quiz can open by itself),
**Notifications** (Android requires one for a background service), and **Unrestricted battery** (so the phone doesn't kill it).
Without the overlay permission, unlocking posts a "tap to answer" notification instead.

Some phones (Xiaomi/MIUI, Oppo/ColorOS, Vivo, Huawei) also need **Autostart** turned on for PADAYON in their own settings.

**iOS:** Apple doesn't let apps detect unlocks or show screens over other apps, so on iPhone only the in-app practice works.

## Adding questions
Edit `lib/data/questions.dart`. Copy an entry, give it a new `id`, and set:
- `level`: `Level.pro`, `Level.sub`, or `Level.both`
- `category`: `analytical`, `verbalEnglish`, `verbalFilipino`, `numerical`, `generalInfo`, `clerical`
- `answer`: the 0-based index of the correct choice (choices are shuffled when shown)

Then run `flutter test`. It checks for duplicate IDs, valid answers, and enough questions per category.
Review the **Current Affairs** items before each exam cycle, because they go out of date.
