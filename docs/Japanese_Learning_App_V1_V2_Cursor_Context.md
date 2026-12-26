# Japanese Learning Companion

## V1 + V2 Product & Technical Context

Cursor context document — Flutter / Android / offline-first

Purpose: provide a single source of truth for implementation and future Cursor prompts.

# 1. Executive Summary

Build a personal Japanese-learning Android app whose main differentiator is micro-learning on device wake: each time the phone becomes interactive, the app surfaces a single Japanese learning card. The first release is intentionally small, offline-first, and frontend-only. V1 uses jmdict-fast for local dictionary lookup and a local/static curriculum file. V2 adds Jotoba for online enrichment and Android Japanese text-to-speech (TTS).

| Version | Goal | In scope |
| --- | --- | --- |
| V1 | Working offline-first learning app | Flutter UI, JMdict local dictionary, static JLPT curriculum, wake/screen-on card, basic preferences, local cache/state as needed for functionality |
| V2 | Rich language-learning experience | Jotoba API, online enrichment, audio/extra data where legally/technically appropriate, Android Japanese TTS, improved pronunciation experience |

# 2. Product Principles

- Offline first: the core learning experience must work without a network connection after initial JMdict data availability.
- Fast on wake: the lock-screen learning surface must appear quickly and must never wait on a network request in V1.
- Micro-learning: one card should be understandable in a few seconds; the app should not feel like a full lesson forced onto the lock screen.
- Learning in context: prefer kanji + reading + meaning, and later support example sentences, audio, and related words.
- Curriculum control: dictionary data supplies language information; a small app-owned curriculum determines what is appropriate for N5/N4/N3 study.
- Future-proof architecture: V1 must have clear seams for Jotoba, TTS, richer examples, and spaced repetition without a rewrite.
- No backend in V1: do not introduce Firebase, Supabase, PostgreSQL, custom REST APIs, or authentication unless a later requirement explicitly needs them.

# 3. High-Level Architecture

```text
Flutter app
│
├── Presentation
│   ├── Home / Today
│   ├── Learn / Word Detail
│   ├── Settings
│   └── Lock-screen card UI (Android-facing)
│
├── Learning domain
│   ├── Curriculum selector
│   ├── Word/kanji models
│   ├── Card selection logic
│   └── Lightweight local state/preferences
│
├── Dictionary layer
│   └── jmdict-fast (V1 local dictionary)
│
├── Android integration
│   └── Screen-on / interactive-state trigger + lock-screen-safe presentation
│
└── V2 adapters (initial interfaces only in V1)
    ├── Jotoba enrichment service
    └── Japanese TTS service
```

jmdict-fast is a Rust-based JMdict engine with Flutter bindings. Its current documentation describes exact/prefix/fuzzy search, English-gloss reverse lookup, deinflection-aware lookup, memory-mapped data, and a Flutter package. The Flutter package can install/load the dictionary and then perform local lookups without a traditional on-device database. The project currently documents a first-run download of roughly 21 MB for the Flutter package. [Source: jmdict-fast repository.]

# 4. V1 — Offline-First Core

## 4.1 V1 Objective

Deliver a usable Android app that teaches one Japanese item whenever the device becomes interactive, with no backend and no dependency on Jotoba or TTS. The core experience should be stable before adding online services or richer pronunciation.

## 4.2 V1 Functional Scope

- Flutter Android application with a clean, premium, minimal Japanese-learning visual language.
- Initialize and access JMdict through jmdict-fast.
- Use a local static curriculum file for the app-owned learning sequence/selection pool.
- Support three basic content types: kanji-focused cards, Japanese vocabulary cards, and kana-focused cards (hiragana/katakana words).
- Show a new card when the device wakes/becomes interactive, using an Android-native integration point.
- Provide a normal in-app word-detail view so the lock-screen card can be explored after unlock.
- Allow basic settings such as enable/disable wake cards, JLPT level/content mode, and card frequency/behavior if practical.
- Persist only the minimum state necessary for V1 (for example, last shown item and simple preferences). Do not build a full SRS database.
- Handle no-network conditions gracefully. If JMdict has not been installed/loaded yet, provide an explicit setup/loading state instead of failing silently.

## 4.3 V1 Non-Goals

- No Jotoba integration.
- No Android Japanese TTS.
- No cloud account, authentication, sync, or backend.
- No full spaced-repetition engine.
- No complex social features, streak systems, gamification, or ads.
- No requirement to display actual full-screen custom lock-screen UI if Android/OEM restrictions make a notification or other system-approved surface more reliable. The implementation should use the safest supported Android mechanism that meets the product intent.

## 4.4 V1 Card Design

The lock-screen card should be glanceable. A recommended default card is:

```text
今日の日本語

食
たべる

taberu

to eat

JLPT N5 · Verb
```

The card should not become crowded. Example sentences, audio controls, detailed conjugation, and secondary metadata belong in the unlocked app view and are future-ready for V2.

## 4.5 V1 Content Model

| Field | Purpose | Example | Owner | V1 |
| --- | --- | --- | --- | --- |
| id | Stable app identifier | n5_tab_001 | App curriculum | Yes |
| surfaceText | Primary displayed Japanese | 食べる | Curriculum/dictionary | Yes |
| reading | Kana reading | たべる | JMdict | Yes |
| romaji | Optional helper | taberu | App transform/curriculum | Optional |
| meaning | English gloss | to eat | JMdict | Yes |
| contentType | kanji / vocabulary / kana | vocabulary | Curriculum | Yes |
| jlptLevel | Study level | N5 | Curriculum | Yes |
| tags | Optional filtering | verb/common | JMdict | Yes if available |
| example | Example sentence | ... | V2 candidate | No |
| audio | Pronunciation asset | URL/file | V2 | No |

## 4.6 V1 Curriculum Strategy

Keep the app-owned curriculum deliberately small and editable. Use JSON bundled with the app (or a generated asset) to define the learning pool, especially for JLPT sequencing. JMdict is a dictionary, not the app curriculum. The curriculum should identify items the user is intended to see, while jmdict-fast enriches those items with authoritative dictionary fields.

```text
assets/curriculum/
  n5.json
  n4.json
  n3.json
```

Example:

```json
{
  "id": "n5_food_taberu",
  "surfaceText": "食べる",
  "reading": "たべる",
  "contentType": "vocabulary",
  "jlptLevel": "N5"
}
```

## 4.7 Android Screen-On / Lock-Screen Integration

Android exposes `ACTION_SCREEN_ON` when the device wakes and becomes interactive. Current Android documentation notes that this broadcast cannot be received through a manifest-declared receiver; it must be registered with `Context.registerReceiver()`. The implementation therefore needs a small native Android component (Kotlin) owned by the Flutter Android layer to observe interactive-state changes and trigger the learning surface.

For actual lock-screen presentation, prefer a system-supported surface over a custom full-screen takeover. Notifications can explicitly control lock-screen visibility, while the user retains final control of notification display. A full-screen intent exists but is intended for urgent use cases and should not be abused for a learning card. The implementation should validate the chosen UX on target Android versions and OEMs.

- Wake event arrives in native Android layer.
- Native layer asks Flutter/domain layer for the next card, or selects from a preloaded lightweight set if the Flutter engine is not available at that moment.
- Present the card using the least intrusive lock-screen-safe mechanism that matches the desired UX.
- Never make the wake path depend on a network request.
- Prevent duplicate triggers for the same interactive transition.
- Gracefully handle devices/OEMs where lock-screen presentation is restricted or user-disabled.

## 4.8 V1 Main User Flows

1. First launch: show a short intro explaining the wake-card concept and request only the permissions/configuration that are actually required.
2. Dictionary setup: initialize jmdict-fast and show a clear loading/download state if the runtime data is not present yet.
3. Choose starting level: default to N5 for a new learner; allow N4/N3 only as an explicit preference.
4. Wake device: show one learning card.
5. Unlock/tap: open the app to a richer detail page for the same item.
6. Next wake: select another eligible card while avoiding immediate repeats.
7. Settings: enable/disable wake cards, select content type mix, and choose JLPT level.

# 5. V2 — Online Enrichment + Pronunciation

## 5.1 V2 Objective

Add richer data and pronunciation without weakening the offline-first core. Jotoba becomes an online enrichment service and Android Japanese TTS becomes the always-available fallback pronunciation mechanism.

## 5.2 Jotoba Integration

Jotoba is an open-source online multilingual Japanese dictionary. Its repository states that public API endpoints are documented and may be used within a reasonable/fair amount. Jotoba combines data from sources including JMdict, KANJIDIC2, KRADFILE, JMnedict and other resources. Its repository also notes that some audio sources are provided through external datasets/services and that the Jotoba project is AGPL-3.0-or-later.

Use Jotoba as an enrichment layer, not the V2 source of truth for the offline core. The app should continue to show the JMdict-derived local result even when Jotoba is unavailable.

- Fetch additional word/kanji information when the user opens a detail page or when the device is online.
- Cache selected enrichment locally for previously encountered items.
- Never block the wake card while waiting for Jotoba.
- Use a service interface such as `DictionaryEnrichmentService` so the rest of the app does not depend directly on Jotoba request shapes.
- Handle API failures, rate limits, timeouts, and malformed responses gracefully.
- Review and comply with source-specific licensing/attribution requirements before shipping redistributed data or audio assets.

## 5.3 Android Japanese TTS

V2 should add Android Japanese text-to-speech as a reliable, device-native pronunciation path. The app should expose a simple speaker action on word detail and optionally on an expanded card view. Prefer TTS as the fallback/always-available path rather than requiring an audio file for every word.

- Confirm a Japanese TTS engine/voice is available before attempting playback.
- Normalize the text passed to TTS so kanji/kana pronunciation matches the intended reading when possible.
- Use the reading field when pronunciation ambiguity would otherwise be high.
- Provide play/stop controls and prevent overlapping speech.
- Keep TTS out of the V1 code path; V1 should compile and function without it.

## 5.4 V2 Enriched Word Model

```text
WordDetail
  id
  surfaceText
  kanjiForms[]
  kanaForms[]
  reading
  romaji
  meanings[]
  partOfSpeech[]
  jlptLevel
  tags[]
  exampleSentences[]
  audio
  pronunciation
  relatedWords[]
  sourceMetadata
```

# 6. Code Architecture & Future-Proofing

Keep external dependencies behind interfaces from the start. This prevents V2 work from rewriting V1 screens.

```dart
abstract class JapaneseDictionary {
  Future<JapaneseEntry?> lookup(String term);
  Future<List<JapaneseEntry>> search(String query);
}

abstract class EnrichmentService {
  Future<EnrichmentResult?> enrich(String term);
}

abstract class PronunciationService {
  Future<void> speak(String text, {String? reading});
  Future<void> stop();
}

class JmdictFastDictionary implements JapaneseDictionary { ... }
class JotobaEnrichmentService implements EnrichmentService { ... } // V2
class AndroidJapaneseTtsService implements PronunciationService { ... } // V2
```

## 6.1 Recommended Project Structure

```text
lib/
  app/
    app.dart
    routes.dart
  core/
    models/
    theme/
    utils/
  features/
    home/
    learn/
    word_detail/
    settings/
    wake_card/
  data/
    curriculum/
    dictionary/
      japanese_dictionary.dart
      jmdict_fast_dictionary.dart
    enrichment/
      enrichment_service.dart
      jotoba_service.dart        # V2 placeholder
    pronunciation/
      pronunciation_service.dart
      android_tts_service.dart   # V2 placeholder
  android/
    native integration / receivers / lock-screen presentation
```

## 6.2 V1 State Without a Full Database

Avoid introducing a full database solely to remember small preferences. SharedPreferences/DataStore or another lightweight local preferences mechanism is sufficient for settings and a tiny amount of state. If later features require real SRS scheduling, user history, or offline caches of large amounts of data, introduce a storage abstraction at that time rather than prematurely committing V1 to a database.

# 7. Testing & Acceptance Criteria

## 7.1 V1 Acceptance Criteria

- Fresh install can initialize/load jmdict-fast successfully.
- App can resolve Japanese words by kanji/kana and display a readable result.
- No network is required for core word lookup after dictionary data is available.
- Wake/screen-on events trigger at most one learning card per intended device-wake cycle.
- Lock-screen card does not require opening the app to render its basic content.
- No immediate duplicate card unless the available pool contains only one item.
- App remains usable if the Android device blocks or limits lock-screen visibility; the fallback state is clear and non-crashing.
- V1 contains no network dependency on Jotoba and no TTS dependency.
- UI remains responsive while dictionary initialization occurs.
- Japanese glyphs render correctly across the supported Android devices.

## 7.2 Device Testing Matrix

| Area | Test | Expected | Notes |
| --- | --- | --- | --- |
| Screen on | Lock/unlock repeatedly | One new eligible card per wake | Check rapid off/on |
| Cold start | Install + first open | Clear dictionary setup state | No crash if download is interrupted |
| Offline | Disable network after setup | Core lookup and wake card work | No Jotoba/TTS in V1 |
| Background | Leave app idle for hours | No unexpected battery drain | Validate receiver/service approach |
| OEM behavior | Test Samsung/Pixel/other target | Best-effort lock-screen presentation | Document OS/OEM differences |
| Accessibility | Large font/display scaling | Core card remains readable | Avoid fixed clipped layouts |
| Japanese text | Kanji/kana combinations | Glyphs render correctly | Test uncommon characters |

# 8. Delivery Plan

1. Create Flutter shell and premium visual foundation.
2. Integrate jmdict-fast and verify dictionary initialization on Android.
3. Create curriculum JSON and basic selection logic.
4. Build in-app word detail screen.
5. Build native screen-on/interactive-state bridge.
6. Connect wake event to card selection and lock-screen-safe presentation.
7. Add basic settings and minimal persistence.
8. Run offline, cold-start, wake-cycle, OEM, and accessibility tests.
9. Freeze V1 interfaces so V2 can add Jotoba and TTS as adapters.

# 9. Explicit Decisions

| Decision | Choice |
| --- | --- |
| Mobile framework | Flutter |
| Target | Android first |
| Dictionary V1 | jmdict-fast / JMdict local engine |
| Dictionary V2 enrichment | Jotoba API |
| Pronunciation V2 | Android Japanese TTS |
| Backend V1 | None |
| Database V1 | None; lightweight preferences only if needed |
| Curriculum | App-owned static JSON/assets |
| Core UX | One Japanese learning card on device wake |
| Offline behavior | Core V1 experience must work offline after dictionary setup |
| Lock-screen strategy | Use the most reliable Android-supported surface; do not force an invasive full-screen takeover |

# 10. Cursor Implementation Context

When generating code from this document, Cursor should treat the following as hard constraints:

- Implement only V1 unless the task explicitly says V2.
- Do not add Jotoba, TTS, a backend, authentication, or a database in V1.
- Do not bypass Android security/policy restrictions to force lock-screen behavior.
- Keep dictionary, curriculum, wake-trigger, presentation, and storage concerns separated.
- Prefer small, testable interfaces and platform adapters over coupling Flutter widgets directly to Android APIs.
- Use real current package APIs instead of inventing package methods; verify package versions and compile after dependency changes.
- Preserve the offline-first principle: the wake path must not depend on network I/O.
- When a platform behavior is OEM/version dependent, document the limitation and provide a graceful fallback rather than pretending the behavior is guaranteed.
- Do not add unrelated UI, libraries, architecture, or features simply because they might be useful later.

# 11. V2 Extension Points to Preserve in V1

- `JapaneseDictionary` interface remains stable so jmdict-fast can stay the source for local data.
- `EnrichmentService` remains absent from the active V1 path but can be introduced without changing card widgets.
- `PronunciationService` remains an interface so V2 can add Android TTS and potentially cached audio later.
- Word detail UI should have reserved, optional sections for examples, audio, and related data instead of hardcoding the V1 layout around only three fields.
- Card selection should accept pluggable content sources/types so SRS and Jotoba-derived content can be added later.
- Keep curriculum data versioned so adding/removing JLPT items does not require rewriting core dictionary code.

# 12. Current Technical References

These references were checked while preparing this plan and should be re-verified at implementation time because Android APIs and package versions can change.

- jmdict-fast repository / Flutter package docs:
- Jotoba open-source repository and API notes:
- Android `ACTION_SCREEN_ON` reference:
- Android notification / lock-screen visibility:
