# Akari V2 — Jotoba Enrichment + Android Japanese TTS

You are continuing development of the existing **Akari** Flutter Android application.

V1 is already implemented.

Before making any changes, read:

`docs/Japanese_Learning_App_V1_V2_Cursor_Context.md`

Also inspect the current codebase and understand the V1 implementation, especially:

* learning item models
* dictionary abstraction
* `jmdict_fast` integration
* learning card UI
* lock-screen Activity / screen-wake flow
* settings
* Android/Flutter platform bridge

Do NOT rebuild V1.

V2 is an additive enhancement to the existing architecture.

---

# 1. V2 goal

The purpose of V2 is to make Akari much more useful as an actual Japanese-learning companion by adding:

1. **Jotoba online dictionary enrichment**
2. **Native Android Japanese Text-to-Speech**
3. Better pronunciation UX
4. Richer word/kanji detail
5. Graceful offline/online behavior

The core V1 experience must remain functional.

The architecture should remain:

```text
                Akari
                  │
        ┌─────────┴─────────┐
        │                   │
   Offline core        Online enrichment
        │                   │
  jmdict-fast             Jotoba
        │                   │
        └─────────┬─────────┘
                  ↓
          Unified learning model
                  │
        ┌─────────┴─────────┐
        │                   │
      Flutter           Android TTS
       UI/audio             │
                           ↓
                    Japanese speech
```

---

# 2. V2 scope

Implement:

### Dictionary enrichment

* Jotoba API client
* word lookup
* kanji lookup
* richer definitions
* additional readings where available
* richer kanji information where available
* example sentences where available
* additional dictionary metadata
* online enrichment of local JMdict data

### Pronunciation

* Android native `TextToSpeech`
* Japanese locale detection
* Japanese voice availability detection
* speak Japanese expression
* speak Japanese reading
* play button in word/kanji detail
* play button on learning card where appropriate
* speech rate control
* graceful fallback when Japanese TTS is unavailable

### UX

* clear online/offline status
* loading/error states for enrichment
* cached enrichment where appropriate
* richer detail page
* pronunciation controls

Do NOT implement:

* SRS
* authentication
* Firebase
* Supabase
* cloud sync
* user accounts
* subscriptions
* ads
* AI explanations
* advanced JLPT analytics

Those remain future scope.

---

# 3. Critical V1 preservation rule

Do not break the V1 offline learning experience.

Even if:

* internet is unavailable
* Jotoba is unavailable
* Jotoba returns an error
* Jotoba is slow
* the TTS engine is unavailable
* Japanese TTS data is missing

the app must still be able to:

```text
show learning item
→
show English meaning
→
show Japanese expression
→
show reading
→
show romaji
```

using V1/local data.

Jotoba and TTS are enhancements, not dependencies for the basic card.

---

# 4. Jotoba architecture

Do not replace `jmdict-fast`.

Keep `jmdict-fast` as the primary local dictionary.

Add Jotoba as an online enrichment source.

Architecture:

```text
Learning Item
      │
      ↓
Local JMdict lookup
      │
      ↓
Base Dictionary Entry
      │
      ├───────────────┐
      │               │
 offline           online
      │               │
      │             Jotoba
      │               │
      └───────┬───────┘
              ↓
      Unified Dictionary Entry
```

The UI should consume a unified model.

It should NOT care whether a field came from JMdict or Jotoba.

---

# 5. Dictionary abstraction

Keep or improve the existing abstraction.

Prefer something like:

```dart
abstract class JapaneseDictionary {
  Future<void> initialize();

  Future<List<JapaneseDictionaryEntry>> lookupExact(String term);

  Future<List<JapaneseDictionaryEntry>> search(String query);
}
```

Add a separate enrichment abstraction:

```dart
abstract class JapaneseDictionaryEnricher {
  Future<JapaneseEnrichment?> enrich(
    JapaneseDictionaryEntry entry,
  );
}
```

Implementation:

```dart
class JotobaEnricher implements JapaneseDictionaryEnricher
```

Do not couple the UI directly to the Jotoba HTTP client.

---

# 6. Jotoba API client

Use the current Jotoba API documentation rather than assuming an old endpoint schema.

The Jotoba project states that its API endpoints are documented and intended for use within fair use.

Before implementing the client:

1. Inspect the current Jotoba API documentation.
2. Verify the current endpoint paths.
3. Verify request format.
4. Verify response structure.
5. Verify error response behavior.
6. Verify rate/fair-use guidance.
7. Verify whether the required data is currently exposed.

Do not guess endpoint formats.

Create a dedicated client:

```text
JotobaApiClient
```

Keep all HTTP implementation there.

Do not spread HTTP calls throughout the app.

---

# 7. Jotoba result types

Create explicit models for the Jotoba response rather than passing raw JSON into the UI.

For example:

```dart
class JotobaWordResult {
  final String? kanji;
  final String? reading;
  final List<String> meanings;
  final List<String> partsOfSpeech;
  final List<JotobaExampleSentence> examples;
}
```

and:

```dart
class JotobaKanjiResult {
  final String kanji;
  final List<String> meanings;
  final List<String> onyomi;
  final List<String> kunyomi;
  final int? strokeCount;
  final int? grade;
}
```

Adapt the fields to the actual current API response.

Do not add fields that the API does not provide.

---

# 8. Jotoba enrichment behavior

When a learning item is displayed:

```text
Local curriculum
        ↓
jmdict-fast
        ↓
render immediately
        ↓
internet available?
        ↓
yes
        ↓
Jotoba enrichment
        ↓
update card/detail UI
```

The UI must never wait unnecessarily for Jotoba before displaying the base learning card.

Preferred behavior:

```text
FAST LOCAL CONTENT
        ↓
Show immediately

ONLINE ENRICHMENT
        ↓
Load afterward
```

This is critical for the lock-screen experience.

---

# 9. Never block the lock-screen card on Jotoba

When the phone wakes:

```text
screen wake
   ↓
select learning item
   ↓
local data
   ↓
show lock-screen card
```

Do NOT:

```text
screen wake
   ↓
Jotoba API request
   ↓
wait for network
   ↓
show card
```

The lock-screen experience must remain instant.

Jotoba enrichment is primarily for:

* the main app
* the detail page
* optional cached metadata
* future richer card versions

The lock-screen card should continue to use reliable local data.

---

# 10. Online/offline state

Introduce a lightweight connectivity check or network-aware service.

You do not need a backend.

The app should understand:

```text
Online
Offline
Unknown
```

When offline:

```text
Jotoba enrichment unavailable
```

But:

```text
JMdict still works
learning cards still work
TTS may still work
```

Do not show scary error UI for normal offline usage.

---

# 11. Jotoba caching

Do NOT introduce a full database.

For V2, use lightweight caching where reasonable.

Possible approach:

```text
Jotoba result
    ↓
in-memory cache
```

and optionally a lightweight persistent cache using existing project preferences/storage infrastructure if appropriate.

Do not add SQLite just for Jotoba caching.

Keep the architecture easy to evolve later.

A cache entry should have enough information to determine whether it is stale.

---

# 12. Jotoba error handling

Handle:

* timeout
* no internet
* HTTP error
* malformed response
* rate limitation
* unexpected response schema

Behavior:

```text
Jotoba fails
    ↓
keep JMdict content
    ↓
do not show broken UI
    ↓
optionally display "More details unavailable"
```

Do not turn an enrichment failure into a learning failure.

---

# 13. Better detail page

V2 should expand the existing detail page.

For a word:

```text
to eat

食べる

たべる

taberu

━━━━━━━━━━━━━━

Meanings

• to eat
• to consume

Part of speech

Verb

Readings

たべる

Examples

毎日、ご飯を食べます。
I eat rice every day.

[ 🔊 Listen ]
```

Use Jotoba-provided data when available.

Do not dump every returned field onto the screen.

Prioritize information useful to a beginner.

---

# 14. Kanji detail page

For example:

```text
study

学

がく

gaku

━━━━━━━━━━━━━━

Meanings
• study
• learning

On'yomi
がく

Kun'yomi
まなぶ

Stroke count
8

JLPT
N5

[ 🔊 Listen ]
```

Use the actual Jotoba data available.

Do not invent missing information.

---

# 15. Example sentences

When Jotoba provides example sentences and translations, display them.

Preferred structure:

```text
Example

毎日、日本語を勉強します。

I study Japanese every day.
```

Keep Japanese and English visually distinct.

English translation must remain prominent enough for the beginner to understand the sentence.

Do not overload the main learning card with examples.

Examples belong primarily on the detail page.

---

# 16. Android Japanese Text-to-Speech

Add native Android Japanese TTS using:

```text
android.speech.tts.TextToSpeech
```

Android's current API supports:

* checking language support
* selecting locale/voice
* setting speech rate
* setting pitch
* speaking text
* checking installed engines/voices

Use the current Android API documentation when implementing this.

---

# 17. TTS architecture

Do NOT implement TTS directly inside random Flutter widgets.

Create a Flutter abstraction:

```dart
abstract class TextToSpeechService {
  Future<void> initialize();

  Future<bool> isJapaneseAvailable();

  Future<void> speakJapanese(String text);

  Future<void> stop();

  Future<void> dispose();
}
```

Then implement it with an Android platform bridge:

```text
Flutter
   │
   │ MethodChannel
   ↓
Android TtsManager
   │
   ↓
TextToSpeech
```

Keep the Android implementation isolated.

---

# 18. Platform channel

Use a dedicated channel, for example:

```text
com.example.akari/tts
```

Replace the namespace with the actual application package name.

Possible methods:

```text
initialize
isJapaneseAvailable
speak
stop
setSpeechRate
setPitch
dispose
```

Do not expose Android implementation classes directly to the Flutter UI.

---

# 19. Japanese locale

Use a Japanese locale such as:

```text
Locale.JAPANESE
```

or the appropriate Japanese BCP-47 locale supported by the implementation.

Before speaking:

1. initialize TTS
2. check Japanese language availability
3. select appropriate Japanese voice/locale
4. return a clear unavailable state if Japanese is not supported

Android explicitly provides `isLanguageAvailable(Locale)` for this purpose.

Do not assume every Android device has Japanese voice data installed.

---

# 20. TTS initialization

TTS is asynchronous.

Do not call `speak()` before initialization completes.

Implement:

```text
App starts
    ↓
TTS manager initialized
    ↓
Japanese availability checked
    ↓
UI knows:
    Ready
    Unsupported
    Missing language data
```

Android's documentation states that a `TextToSpeech` instance must complete initialization before it is used.

---

# 21. Android 11+ TTS manifest requirement

Inspect the app's current Android manifest.

For Android 11+ TTS discovery, ensure the appropriate `<queries>` declaration for the TTS service is present when required by the target SDK:

```xml
<queries>
    <intent>
        <action android:name="android.intent.action.TTS_SERVICE" />
    </intent>
</queries>
```

Use the current Android documentation as the source of truth.

Do not add unrelated manifest entries.

---

# 22. TTS controls

Add a speaker button:

```text
[ 🔊 ]
```

to:

* learning card where appropriate
* detail page
* word detail
* kanji detail when a readable pronunciation/word is available

The button should:

```text
tap
 ↓
speak Japanese
```

It should NOT speak the English translation by default.

The purpose is Japanese pronunciation practice.

---

# 23. TTS behavior by card type

### Vocabulary

Example:

```text
to eat

食べる
たべる
taberu

🔊
```

Pressing speaker:

```text
食べる
```

### Hiragana

If the card is teaching:

```text
ぬ
nu

いぬ
inu
dog
```

speaker may pronounce:

```text
ぬ
```

or optionally the example word based on the card design.

Choose the behavior that is most pedagogically useful and make it consistent.

### Katakana

For:

```text
hotel
ホテル
hoteru
```

speaker should pronounce:

```text
ホテル
```

### Kanji

A standalone kanji often has multiple readings.

Do NOT arbitrarily choose a pronunciation and imply that it is the only pronunciation.

For a standalone kanji card:

* show the reading being taught
* speak that reading
* or speak a representative word associated with the selected reading

The UI should make this relationship clear.

---

# 24. Speech rate

Because the target user is a Japanese beginner, default to a slightly slower Japanese pronunciation than normal conversation.

Expose a setting:

```text
Japanese speech speed
```

Possible values:

```text
Slow
Normal
Fast
```

Map these to reasonable `TextToSpeech.setSpeechRate()` values.

Do not use extreme values that sound unnatural.

---

# 25. Pitch

Do not expose pitch control in V2 unless there is a clear UX reason.

Keep the default voice pitch.

The primary V2 pronunciation controls should be:

```text
Play
Stop
Speech speed
```

---

# 26. TTS fallback behavior

If Japanese TTS is unavailable:

```text
🔊 Japanese pronunciation unavailable
```

Do NOT crash.

Do NOT silently switch to English pronunciation.

Do NOT use an unrelated locale.

The user should understand why playback is unavailable.

Optionally provide:

```text
Open Android TTS settings
```

only if doing so is practical and reliable.

---

# 27. TTS resource lifecycle

Make sure the TTS instance is released properly.

When it is no longer needed:

```text
shutdown()
```

Android's documentation explicitly recommends calling `shutdown()` when finished with the TTS instance to release native resources.

Avoid memory leaks.

---

# 28. V2 lock-screen behavior

Do not significantly change the V1 lock-screen experience.

The lock-screen card remains:

```text
FAST
OFFLINE
LOCAL
```

Jotoba and TTS should not become required for it.

The lock-screen card may gain a small speaker button only if it is technically practical and does not create an unstable background TTS flow.

Do not make the lock-screen experience depend on internet.

---

# 29. Jotoba + JMdict precedence

Define clear precedence.

Recommended:

### Local core fields

Use JMdict as the baseline for:

* expression
* readings
* meanings
* basic lexical information

### Jotoba enrichment

Use Jotoba for:

* additional meanings
* examples
* richer kanji information
* alternate readings where available
* additional dictionary metadata

Do not blindly replace local fields with online data.

Create a merge layer:

```text
JMdictEntry
     +
JotobaEnrichment
     ↓
UnifiedJapaneseEntry
```

---

# 30. Unified model

Create something conceptually like:

```dart
class UnifiedJapaneseEntry {
  final String expression;
  final String? reading;
  final String? romanization;

  final List<String> meanings;

  final List<String> partsOfSpeech;

  final List<ExampleSentence> examples;

  final List<String> onyomi;
  final List<String> kunyomi;

  final int? strokeCount;
  final int? grade;

  final String? jlptLevel;

  final bool hasOnlineEnrichment;
}
```

Only include fields actually supported by V1 + V2 sources.

Do not fake information.

---

# 31. Beginner-first content hierarchy remains mandatory

The UX rule introduced in the V1 correction pass remains in force.

English is the primary explanatory language.

Japanese is the language being learned.

For example:

```text
to eat

食べる

たべる

taberu

🔊
```

NOT:

```text
食べる
たべる

some English text hidden at bottom
```

V2's richer dictionary information should not make the UI harder for beginners.

---

# 32. UI for online enrichment

When Jotoba data is loading:

```text
Base content
already visible

Loading more details...
```

Do not show a blocking spinner over the entire page.

When it succeeds:

```text
More information
```

appears naturally.

When it fails:

```text
Base dictionary information remains
```

No disruptive error modal.

---

# 33. Settings additions

Expand Settings with:

```text
Japanese pronunciation
[ ON/OFF ]

Speech speed
[ Slow / Normal / Fast ]

Online dictionary enrichment
[ ON/OFF ]
```

Diagnostic section:

```text
Dictionary
JMdict: Ready

Online enrichment
Jotoba: Available / Offline / Error

Japanese TTS
Available / Unavailable

Japanese voice
Ready / Missing
```

Do not overcomplicate the settings page.

---

# 34. Performance requirements

The app must remain responsive.

Do not perform expensive work synchronously on the main Flutter UI thread.

Jotoba network calls should be asynchronous.

TTS initialization should be asynchronous.

Dictionary lookup should remain efficient.

The home card should appear immediately using local data.

---

# 35. Security and networking

Use HTTPS only.

Do not hardcode secrets.

Do not introduce API keys unless the current Jotoba API explicitly requires one.

Do not store unnecessary user information.

Use reasonable timeouts.

Handle malformed responses safely.

Do not log complete API payloads in release builds.

---

# 36. Dependency discipline

Before adding any dependency:

1. Check whether the platform API already solves the problem.
2. Check the package's maintenance status.
3. Verify Flutter/Dart compatibility.
4. Avoid packages that duplicate native Android TTS.
5. Avoid packages that duplicate the Jotoba client unnecessarily.

For TTS, prefer the Android platform API rather than introducing a heavy package unless the existing project has a strong reason to use one.

---

# 37. Testing requirements

Add tests for:

### Jotoba

* request construction
* response parsing
* malformed response handling
* timeout handling
* offline handling
* enrichment merge logic

### Dictionary merge

Test:

```text
JMdict only
JMdict + Jotoba
JMdict + failed Jotoba
JMdict + partial Jotoba
```

### TTS

Test the Flutter service abstraction with mocked platform responses where practical.

Verify:

* initialize
* Japanese available
* Japanese unavailable
* speak
* stop
* dispose
* errors

### UI

Test:

* speaker button visibility
* loading state
* enrichment state
* offline fallback
* English-first hierarchy

---

# 38. Real-device testing

V2 must be tested on the actual Android phone.

Verify:

### Jotoba

* online lookup works
* no-network fallback works
* slow-network behavior works

### TTS

* Japanese speech plays
* Japanese voice exists
* missing Japanese voice is handled
* speech speed changes
* stop works

### Lock screen

* V1 lock-screen card still works
* V2 changes do not break screen-wake behavior

---

# 39. Acceptance criteria

V2 is complete when:

## Jotoba

* Jotoba is integrated behind a clean service abstraction.
* JMdict remains the local/offline dictionary.
* Jotoba enriches entries when internet is available.
* Base content renders before Jotoba finishes.
* Jotoba failures never break the app.
* No backend is introduced.

## TTS

* Native Android `TextToSpeech` is integrated.
* Japanese locale availability is checked.
* User can hear Japanese pronunciation.
* TTS can be stopped.
* Speech speed can be changed.
* Missing Japanese TTS data is handled gracefully.
* TTS resources are properly released.

## UX

* English remains the primary learner-facing language.
* Japanese remains the learning target.
* Richer data is placed mainly on the detail page.
* Speaker buttons are intuitive.
* Offline behavior remains excellent.

## Architecture

* V1 code remains intact.
* Jotoba is isolated behind a service.
* Android TTS is isolated behind a platform service.
* UI does not directly depend on HTTP or Android native APIs.
* V3 can add SRS later without major architecture changes.

---

# 40. Final architecture target

The final V2 architecture should look approximately like:

```text
                         AKARI
                           │
                 ┌─────────┴─────────┐
                 │                   │
             Local Core          Online Layer
                 │                   │
            jmdict-fast            Jotoba
                 │                   │
                 └────────┬──────────┘
                          ↓
                 Dictionary Repository
                          │
                          ↓
                   Unified Entry
                          │
             ┌────────────┼────────────┐
             │            │            │
             ↓            ↓            ↓
          Learning      Details      TTS
            Card          Page         │
             │            │            │
             │            │       Android TTS
             │            │
             └──────┬─────┘
                    ↓
             Lock-screen / App UI
```

The guiding principle remains:

> **Akari should always be useful offline, while V2 makes it richer whenever the network and Android speech capabilities are available.**

Implement V2 incrementally.

Before coding:

1. Read the existing project.
2. Read `docs/Japanese_Learning_App_V1_V2_Cursor_Context.md`.
3. Inspect the current V1 dictionary abstraction.
4. Inspect the current lock-screen implementation.
5. Inspect the current learning item/card models.
6. Inspect the Android platform bridge.
7. Confirm the current Flutter/Dart/Android versions.
8. Verify the current Jotoba API documentation.
9. Verify the current Android TTS APIs.

Then implement the V2 features without rewriting the application.
