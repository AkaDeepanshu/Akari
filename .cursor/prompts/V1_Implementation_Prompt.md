# Japanese Learning App — V1 Implementation Prompt

You are working inside an empty Flutter project.

Before making any code changes, read and fully understand:

`docs/Japanese_Learning_App_V1_V2_Cursor_Context.md`

That document is the authoritative product and technical context for this project.

## 1. Your role

Act as a senior Flutter + Android engineer.

Your job is to implement **V1 only** of the Japanese learning app described in the context document.

Do not implement V2 features.

Do not over-engineer the project.

The primary goal of V1 is:

> Build a polished Flutter mobile app that can use `jmdict-fast` locally and show a Japanese learning card whenever the Android device becomes interactive / the screen wakes, using a best-effort Android lock-screen notification/card approach.

The app should feel production-quality even though it is an early version.

---

# 2. V1 scope

V1 contains only these major capabilities:

1. Flutter application foundation
2. Clean premium Japanese-learning UI
3. Local JMdict dictionary powered by `jmdict-fast`
4. A small local/static learning curriculum
5. Japanese vocabulary / kanji cards
6. Random / sequential card selection
7. Android screen-on detection
8. Lock-screen-visible learning notification/card
9. Basic app settings required for enabling/disabling the feature
10. Proper Android-native integration through a Flutter platform bridge
11. Error handling and graceful offline behavior

V1 explicitly does NOT include:

* Jotoba
* Android Japanese TTS
* SRS
* Firebase
* Supabase
* PostgreSQL
* SQLite
* Cloud sync
* User authentication
* Backend
* API server
* login
* analytics
* ads
* subscriptions
* push notifications
* pronunciation audio
* pitch-accent data
* advanced progress tracking
* remote dictionary requests
* AI-generated content
* complex JLPT analytics

Do not implement any V2 feature just because it seems useful.

Keep the code structured so V2 can be added later without major rewrites.

---

# 3. Important architecture principle

V1 is OFFLINE-FIRST.

The core dictionary functionality must work without internet after the JMdict package/data has been initialized.

Use:

`jmdict_fast`

as the local dictionary engine.

Current jmdict-fast Flutter usage should be verified against the current package/documentation instead of assuming an old API.

The expected integration is conceptually:

```dart
final dict = await JmdictFast.install();
final hits = await dict.lookupExact(term: '食べる');
```

Do not blindly copy this example if the currently installed package exposes a different API. Inspect the current package API and adapt correctly.

The project should use a pinned package version rather than relying on an unpinned future version.

---

# 4. First task: inspect the existing project

Before implementing anything:

1. Inspect the complete Flutter project structure.
2. Inspect `pubspec.yaml`.
3. Inspect Android configuration.
4. Determine the Flutter version / Dart version.
5. Determine Android minSdk / targetSdk / compileSdk.
6. Determine whether the project uses Kotlin DSL or Groovy.
7. Inspect the existing `MainActivity`.
8. Do not unnecessarily replace generated Flutter files.
9. Preserve the existing project setup unless there is a real reason to change it.

Then make a short internal implementation plan based on the actual repository.

Do not assume the project is configured exactly like a standard template.

---

# 5. Recommended architecture

Use a clean feature-oriented structure.

A reasonable starting structure is:

```text
lib/
├── main.dart
├── app/
│   ├── app.dart
│   └── theme/
│       ├── app_theme.dart
│       └── app_colors.dart
│
├── core/
│   ├── constants/
│   ├── models/
│   ├── services/
│   └── utils/
│
├── features/
│   ├── home/
│   │   ├── presentation/
│   │   └── widgets/
│   │
│   ├── learning/
│   │   ├── data/
│   │   ├── domain/
│   │   ├── services/
│   │   └── presentation/
│   │
│   └── settings/
│       └── presentation/
│
└── platform/
    └── android/
        └── screen_wake_service.dart
```

You may adjust this structure when it improves maintainability, but keep responsibilities clearly separated.

---

# 6. Data model

Create a simple model for a learning item.

Something similar to:

```dart
class JapaneseLearningItem {
  final String id;
  final String expression;
  final String? reading;
  final List<String> meanings;
  final LearningItemType type;
  final String jlptLevel;
}
```

Possible types:

```dart
enum LearningItemType {
  kanji,
  vocabulary,
  hiragana,
  katakana,
}
```

Do not add unnecessary fields yet.

The model should be designed so V2 can later add:

* audio
* pitch accent
* example sentences
* frequency
* source
* Jotoba metadata

without breaking the V1 design.

---

# 7. Local curriculum

Do NOT attempt to build a complete JLPT dictionary into V1 manually.

Create a small local curriculum file under assets, for example:

```text
assets/data/learning_items.json
```

Start with a small curated set of Japanese items that are useful for demonstrating the system.

Include a mixture of:

### Kanji

```text
日
月
人
大
小
山
川
学
食
先
```

### Vocabulary

```text
食べる
飲む
学生
先生
学校
日本
友達
```

### Hiragana examples

```text
あい
いえ
いぬ
ねこ
```

### Katakana examples

```text
ホテル
コンビニ
テレビ
パン
```

The exact initial dataset can be small.

The purpose is to prove the architecture.

Do not claim these items represent an official complete JLPT list.

The curriculum should remain separate from the JMdict dictionary engine.

---

# 8. JMdict integration

Create a dictionary service abstraction rather than calling jmdict_fast directly throughout the UI.

For example:

```dart
abstract class JapaneseDictionary {
  Future<void> initialize();

  Future<List<JapaneseDictionaryEntry>> lookupExact(String term);

  Future<List<JapaneseDictionaryEntry>> search(String query);
}
```

Then implement:

```dart
class JmdictFastDictionary implements JapaneseDictionary
```

This separation is intentional.

Later V2 may introduce:

```text
JotobaDictionary
```

or enrichment services without changing the UI layer.

The UI should not know whether the data came from JMdict, Jotoba, or another source.

---

# 9. Dictionary initialization

On first application launch:

1. Initialize Flutter.
2. Initialize `jmdict-fast`.
3. Show an appropriate initialization/loading experience.
4. Handle first-time dictionary download/setup.
5. Do not make the user stare at a blank screen.
6. Display clear progress or status if initialization takes noticeable time.
7. Once initialized, cache/use the local dictionary normally.

Do not build a custom database for JMdict.

Do not copy the entire dictionary into JSON.

Use the library's intended loading mechanism.

The jmdict-fast project specifically supports Flutter and local memory-mapped dictionary data, so preserve that architecture.

---

# 10. Learning item resolution

The learning curriculum provides the words/items we want to teach.

JMdict enriches them.

Conceptually:

```text
learning_items.json
        │
        ↓
   "食べる"
        │
        ↓
 JmdictFastDictionary
        │
        ↓
 dictionary entry
        │
        ├── expression
        ├── reading
        ├── meanings
        └── metadata
```

Create a service responsible for resolving curriculum items into display-ready learning cards.

If a dictionary lookup fails:

* do not crash
* use the static curriculum data where possible
* show a graceful fallback
* log the issue in debug mode

---

# 11. Learning card design

The core card should look premium, minimal, and educational.

Example:

```text
今日の日本語

食べる

たべる

to eat

N5 · Vocabulary
```

For kanji:

```text
今日の日本語

食

ショク / た.べる

eat / food

N5 · Kanji
```

For hiragana:

```text
今日の日本語

ぬ

nu

いぬ — dog
```

For katakana:

```text
今日の日本語

コンビニ

konbini

convenience store
```

Do NOT clutter the card.

The lock-screen version should be simpler than the in-app version.

---

# 12. In-app home screen

Build a polished home screen.

It should communicate the concept immediately:

```text
今日の日本語

Your Japanese, one moment at a time.

[ Current learning card ]

Next card
```

Suggested sections:

* Current Japanese card
* Today / learning count placeholder
* Current JLPT level
* Start Learning button
* Settings entry

Do not build complicated progress analytics in V1.

Use subtle Japanese-inspired visual language without making the UI look like a stereotypical anime app.

The product should feel premium, calm, modern, and international.

---

# 13. Learning behavior

Implement a simple V1 card selection mechanism.

For example:

```text
load curriculum
       ↓
shuffle
       ↓
show next item
       ↓
next screen wake
       ↓
show another item
```

Avoid repeats where reasonably possible within the current in-memory session.

You do NOT need persistent SRS in V1.

You do NOT need long-term learning history.

Do not introduce a database just to remember card history.

A simple in-memory or lightweight preference-based index is sufficient.

---

# 14. Android screen-on behavior

This is one of the most important V1 requirements.

The desired behavior is:

```text
Phone becomes interactive
        ↓
Android detects screen wake
        ↓
App selects next learning item
        ↓
Lock-screen-visible notification/card
        ↓
User sees Japanese content
```

Android's current documentation indicates that:

* `Intent.ACTION_SCREEN_ON` is sent when the device becomes interactive.
* It must be received through an explicitly registered receiver.
* It cannot be received through a manifest-declared component.
* Android may defer some broadcasts when an app is cached.

Therefore:

DO NOT assume that a simple manifest receiver will solve the requirement.

DO NOT use an accessibility service.

DO NOT use an overlay window to cover the user's lock screen.

DO NOT use a full-screen intent as a workaround.

DO NOT request unnecessary permissions.

Do not create an invasive lock-screen replacement.

---

# 15. Native Android bridge

Implement the screen-wake integration using a native Android component and a Flutter platform bridge.

A recommended architecture is:

```text
Flutter
   │
   │ MethodChannel
   ↓
Android native layer
   │
   ├── ScreenWakeManager
   │
   └── BroadcastReceiver
          │
          └── ACTION_SCREEN_ON
```

The native layer should notify Flutter when appropriate.

For example:

```text
screen_on
```

or another clearly named event.

Use a dedicated channel such as:

```text
com.example.japanese_learning/screen_wake
```

Replace the package/channel naming with the actual package identifier used by the project.

Keep Android-specific implementation isolated from Flutter UI code.

---

# 16. Notification/card behavior

For V1, use a lock-screen-visible Android notification as the practical implementation of the "lock screen card".

The notification should contain:

```text
今日の日本語

食べる
たべる
to eat
```

It should be visually clean.

Use Android notification APIs appropriate for the project's target SDK.

Create a dedicated notification channel.

Allow the user to disable the feature.

Respect Android notification and lock-screen visibility controls.

Do not silently bypass system-level notification settings.

If Android restrictions prevent guaranteed delivery under some device states, the app should degrade gracefully rather than attempting unsafe hacks.

---

# 17. Notification interaction

When the user taps the card:

```text
Lock screen notification
        ↓
tap
        ↓
open app
        ↓
show full learning card
```

The full learning card can show:

* expression
* reading
* meaning
* JLPT level
* item type
* dictionary details available in V1

Keep this simple.

---

# 18. First-run flow

The first launch should explain what the app does.

Suggested flow:

```text
Welcome

Learn a little Japanese
every time your phone wakes up.

[ Get Started ]
```

Then:

```text
Dictionary setup

Preparing the offline Japanese dictionary...

[ progress/status ]
```

Then:

```text
Enable learning cards

Allow the app's Japanese
learning notification to appear
on your lock screen.

[ Open settings / Enable ]
```

Only ask for permissions/settings that are actually required.

Do not request unrelated permissions.

---

# 19. Settings

Create a basic settings page.

Include:

```text
Learning Cards
[ ON / OFF ]

Current Level
N5

Card Types
☑ Kanji
☑ Vocabulary
☑ Hiragana
☑ Katakana
```

These settings can initially be stored using a simple lightweight preferences mechanism.

Do not introduce a database.

Add a small diagnostic section if useful:

```text
Dictionary
Ready

Screen Wake
Available / Unavailable

Notifications
Enabled / Disabled
```

This will make development and testing easier.

---

# 20. UI requirements

The UI should be:

* modern
* premium
* calm
* minimal
* readable
* Japanese-language-learning focused
* responsive
* accessible
* comfortable on small and large Android screens

Typography is important because Japanese glyphs can require different font behavior than Latin text.

Use Flutter's font fallback correctly.

Do not assume a Latin font will render all Japanese glyphs consistently.

Avoid excessive gradients, glassmorphism, unnecessary illustrations, or cartoon styling.

The application should look like a serious language-learning product.

---

# 21. Error states

Handle at minimum:

### Dictionary initialization failure

Show:

```text
We couldn't prepare the offline dictionary.

Retry
```

### Dictionary lookup failure

Fallback gracefully to static data.

### Notification permission disabled

Show:

```text
Learning cards are turned off
because notifications are disabled.

Open Settings
```

### Android feature unavailable

Do not crash.

Show an informative status.

---

# 22. Testing requirements

Add appropriate tests where practical.

At minimum test:

### Dart

* curriculum parsing
* learning item model
* card selection
* dictionary service abstraction
* fallback behavior

### Android/native

Manually verify:

1. App starts.
2. Dictionary initializes.
3. Home screen loads.
4. Learning card renders.
5. Notification permission flow works.
6. Notification appears.
7. Tapping notification opens app.
8. Screen wake event is received when possible.
9. A new learning item is selected.
10. Feature can be disabled.
11. App doesn't crash if notification access is disabled.
12. App doesn't crash if dictionary initialization fails.

Do not claim that screen-wake behavior is guaranteed in every OEM/background state.

Test on a real Android device.

---

# 23. Logging

Create clean debug logs for:

```text
Dictionary initialization
Dictionary lookup
Screen wake detected
Learning item selected
Notification posted
Notification permission state
Initialization failures
```

Avoid excessive logging in release behavior.

Do not log sensitive user data.

---

# 24. V1 acceptance criteria

V1 is considered complete only when all of these are true:

### Dictionary

* `jmdict-fast` is integrated.
* Dictionary initialization works.
* Lookup works locally.
* No backend is required.
* App can perform basic Japanese word lookups offline after initialization.

### Learning

* Local curriculum exists.
* Cards can be selected.
* Kanji cards work.
* Vocabulary cards work.
* Hiragana cards work.
* Katakana cards work.

### Android

* Screen-wake integration exists.
* Native Android receiver is isolated from Flutter UI.
* Flutter/native communication works.
* A lock-screen-visible notification/card can be shown.
* Notification can be disabled.
* The app handles unavailable/disabled system capabilities gracefully.

### UI

* Home screen looks polished.
* Learning card is polished.
* Settings are functional.
* Japanese text renders correctly.
* No obvious layout overflow.

### Engineering

* No backend.
* No cloud database.
* No Jotoba.
* No TTS.
* No SRS.
* No unnecessary dependencies.
* Code is modular enough for V2.

---

# 25. V2 compatibility requirements

Although you are implementing V1 only, structure the code so V2 can later add:

```text
Jotoba
Android Japanese TTS
AudioManager
Example sentences
Additional dictionary metadata
Pronunciation information
SRS
Persistent progress
```

Do not add V2 implementations now.

The following abstractions should be future-friendly:

```text
JapaneseDictionary
LearningItemRepository
LearningCardService
AudioService
ScreenWakeService
NotificationService
```

Only implement the V1 portions that are actually required.

---

# 26. Important V2 boundary

Do not:

```text
❌ Call Jotoba
❌ Add HTTP clients just for Jotoba
❌ Add TTS
❌ Download audio
❌ Add remote APIs
❌ Add cloud storage
```

V1 should remain offline-first.

---

# 27. Dependency discipline

Before adding a package:

1. Check whether Flutter/Dart/Android standard functionality already solves the problem.
2. Prefer a small number of mature dependencies.
3. Verify current package compatibility with the project's Flutter/Dart/Android versions.
4. Avoid abandoned packages.
5. Do not add a package merely for convenience.

For `jmdict_fast`, verify the currently available pub.dev package/API before coding.

---

# 28. Implementation sequence

Implement in this order:

## Phase 1 — Project foundation

* inspect project
* establish architecture
* create theme
* create models
* create basic navigation

## Phase 2 — Local curriculum

* add JSON asset
* add parser/repository
* create learning item model
* create basic selection service

## Phase 3 — jmdict-fast

* add dependency
* initialize dictionary
* implement dictionary abstraction
* implement lookup
* handle failure/loading states

## Phase 4 — Learning UI

* home screen
* learning card
* item detail
* next item interaction

## Phase 5 — Android notifications

* notification channel
* notification service
* lock-screen-visible content
* permission/status handling

## Phase 6 — Screen wake

* native Android `ACTION_SCREEN_ON`
* receiver lifecycle
* MethodChannel/EventChannel bridge
* select next card
* publish notification

## Phase 7 — Settings

* enable/disable cards
* item type selection
* current level placeholder
* diagnostic status

## Phase 8 — Polish and testing

* animations
* spacing
* typography
* error states
* device testing
* cleanup
* tests

---

# 29. Before coding

Do not immediately start editing many files.

First inspect the repository and then implement the architecture incrementally.

After each major phase:

1. run formatter
2. run analyzer
3. run tests
4. build the Android app when appropriate
5. fix errors before continuing

Do not leave known compile errors for later.

---

# 30. Final instruction

Build V1 as a real, maintainable Flutter application rather than a throwaway prototype.

The central product principle is:

> Every time the user wakes their phone, they should have a chance to learn one small piece of Japanese.

The implementation should prioritize:

```text
Offline
        ↓
Fast
        ↓
Reliable
        ↓
Minimal
        ↓
Premium UI
        ↓
Future-proof architecture
```

Do not implement beyond V1 scope.

Do not replace the architecture with a backend-based solution.

Do not add V2 functionality.

Start by inspecting the repository and `docs/Japanese_Learning_App_V1_V2_Cursor_Context.md`, then implement V1 incrementally.
