# Mafia — Pass & Play Mobile Game Blueprint

A complete, implementation-ready development blueprint for a **100% offline, single-device Pass & Play** Mafia social deduction game targeting **Android & iOS**, built with **Flutter**.

---

## 1. Product Vision & Locked Decisions

| Aspect | Decision |
| --- | --- |
| **Game Mode** | Local **Pass & Play ONLY** (all players share one smartphone) |
| **Player Count** | **Min 4** players · **Recommended 5–12** · **Soft max 16–20** (practical for passing one phone) |
| **Platform & Stack** | **Flutter** (64-bit mobile only: Android `arm64-v8a` & iOS 15.0+ `arm64`, portrait-locked) |
| **Backend / Network** | **None (100% offline-first)** — zero servers, accounts, telemetry, or runtime network fetches (including fonts) |
| **Role Roster** | Classic core (**Mafia, Villager, Doctor, Detective**) + toggleable specials (**Jester, Vigilante, Bodyguard, Judge**) |
| **Night Phase Modes** | Both **Auto-Narrated Pass & Play** (no moderator needed) and **Optional Human Moderator** mode (Moderator is excluded from the secret role-assigned player list) |
| **Visual Theme** | **Noir / Midnight Mystery** (dark OLED-friendly palette, crimson & antique gold accents, dramatic card flips) |
| **Audio / Narration** | **Text + bundled SFX** for MVP (`audioplayers`); optional **`flutter_tts`** spoken cues deferred to Phase 2 |
| **Persistence** | **`shared_preferences`** with JSON-encoded `GameState` + explicit `schemaVersion` |
| **Monetization** | **Completely free** — zero ads, zero IAP (portfolio / hobby project) |

---

## 2. Core Gameplay Loop, Rules & State Machine

### 2.1 State Machine

```mermaid
stateDiagram-v2
    [*] --> Home
    Home --> Rules: Rules
    Home --> Settings: Settings
    Home --> Setup: New Game
    Home --> ActiveMatch: Quick Resume
    Rules --> Home: Back
    Settings --> Home: Back
    Setup --> RoleDealHandoff: Start Game

    state RoleDeal {
        RoleDealHandoff --> RoleReveal: Hold to reveal
        RoleReveal --> RoleDealHandoff: Next player
    }
    RoleDeal --> NightPassHandoff: All roles viewed (Pass & Play)
    RoleDeal --> NightModerator: All roles viewed (Moderator)

    state NightPassLoop {
        NightPassHandoff --> NightPassTurn: Hold to reveal
        NightPassTurn --> NightPassHandoff: Next living player (seating order)
    }
    NightPassLoop --> DaySummary: All living players done -> Resolve
    NightModerator --> DaySummary: Host submits all actions -> Resolve

    DaySummary --> Victory: Win condition met
    DaySummary --> Discussion: Game continues
    Discussion --> Voting: Timer ends / Ready

    state VotingFlow {
        Voting --> Revote: Tie (runoff candidates)
        Revote --> Voting: Re-cast
    }
    Voting --> EliminationResult: Majority / Skip / Double-tie no-kill
    Revote --> EliminationResult: Decided / Still tied -> no kill

    EliminationResult --> Victory: Win condition met
    EliminationResult --> NightPassHandoff: Continue (Pass & Play)
    EliminationResult --> NightModerator: Continue (Moderator)

    ActiveMatch --> NightPassHandoff: Resume saved phase
    ActiveMatch --> Discussion: Resume saved phase
    Victory --> Home: Done
    Victory --> Setup: Play Again (keep players)
```

### 2.2 Win Conditions & Edge Cases

Checked **after every Night resolution** and **after every Day elimination**:

1. **Jester Win (Day elimination only, if enabled)**
   - Triggered immediately when the Jester is eliminated by Day vote (never triggered by Night kills).
   - **Default**: Game ends immediately with **Jester** as sole winner (`solo override`).
   - **Optional toggle**: *Continue After Jester Win* — records Jester as a winner in `matchWinners` and continues Town vs. Mafia until one of them also wins.
2. **Town Win**
   - `livingMafia == 0` and `livingTown > 0`.
3. **Mafia Win (Jester-safe parity)**
   - `livingMafia >= livingNonMafia` (where `livingNonMafia` counts **all living non-Mafia players**, including Town and living Solo roles like Jester).
   - *Why:* Using `livingTown` alone would falsely trigger a Mafia victory with `1 Mafia + 1 Villager + 1 Jester` alive even though non-Mafia players still hold voting majority.
4. **Simultaneous Elimination / Mutual Destruction**
   - Example: Vigilante kills the last Mafia on the same night Mafia kills the last Town (`livingMafia == 0 && livingTown == 0`).
   - **Default**: **Town Wins** (configurable to **Draw / Mutual Destruction**).
5. **Stalemate Prevention**
   - Doctor **cannot self-save two consecutive nights** by default, preventing an unwinnable `1 Mafia vs. 1 Doctor` infinite loop.
   - If Vigilante has `0` bullets remaining and no killer can finish the game, normal parity still applies.

### 2.3 Night Collection Order vs. Resolution Order

> [!IMPORTANT]
> **Critical anti-leak separation:**
> - **Pass & Play Collection Order**: Strictly **physical seating order** (`Player 1 → 2 → 3 → … → N`, skipping dead players). **NEVER** wake players in role order during Pass & Play, or everyone will deduce roles from turn sequence. Actions are buffered in memory/state and resolved *only after the final living player finishes*.
> - **Human Moderator Collection Order**: Everyone's eyes are closed, so Moderator wakes living roles in **canonical role order** (`Bodyguard → Mafia → Doctor → Vigilante → Detective`) and records each choice.
> - **Resolution Order**: Always identical regardless of mode.

### 2.4 Multi-Mafia Kill Consensus (Pass & Play)

When 2 or more Mafia members are alive:
- Each living Mafia player sees their living Mafia teammates **and** the current target selected by teammates who have already taken their Night turn.
- Later Mafia members can either agree with a teammate's pick or place their vote on another target.
- After all living Mafia act:
  - Target with the most votes is selected as the Mafia kill.
  - **Tie-breaker default**: **Random selection among tied Mafia targets** (optional toggle: *Designated Godfather* — one Mafia member's vote breaks ties; or *No kill on tie*).
- In **Moderator mode**, Mafia silently agree by pointing/nodding, and the host records one target directly.

### 2.5 Night Resolution Order & Truth Table

Executed deterministically by pure-Dart `NightResolver`:

1. **Validate inputs**: Reject dead targets (except self-checks); enforce cooldowns (`doctorLastSavedId`, `bodyguardLastGuardedId`) and `vigilanteAmmo > 0`.
2. **Collect lethal attack intents**:
   - `mafiaTarget` (optional; skipped if *No-Kill Night 1* toggle is active on Night 1 or Mafia abstained)
   - `vigilanteTarget` (optional; decrements `vigilanteAmmo` by 1)
   - *(Default: **Bodyguard intercepts all night kills** — both Mafia and Vigilante — configurable if you want Mafia-only.)*
3. **Apply Bodyguard redirection**:
   - If an attack targets `guardedPlayer` (and `bodyguard` is alive and `guardedPlayer != bodyguard`), redirect that attack to `bodyguard`.
   - If **both** Mafia and Vigilante target `guardedPlayer`, Bodyguard takes the hit once (does **not** die twice; single `bodyguard.id` added to pending lethal hits).
4. **Apply Doctor heal**:
   - Remove `doctorTarget` from the pending lethal hit set.
   - *(This cleanly covers both cases: if Doctor heals Alice **and** Bodyguard guards Alice, the attack was redirected to Bodyguard first—so Bodyguard dies unless Doctor healed Bodyguard!)*
   - **Alternative rule toggle**: *Doctor-First Protection* (if Doctor heals Alice, Alice is already immune so Bodyguard does **not** die needlessly).
5. **Finalize deaths & Vigilante guilt**:
   - Deduplicate `killedPlayerIds`.
   - If *Vigilante Guilt* toggle is enabled and Vigilante killed a Town member, flag `vigilantePendingSuicide = true` (eliminated at the end of the following Night).
6. **Detective Investigation Report**:
   - Returns **Mafia** vs. **Not Mafia** (`Jester` reads as *Not Mafia* by default — configurable).
   - **Pass & Play timing**: Shown **immediately** inside Detective's Night turn right after confirming the target (even if that target ends up dying later that same night — Detective still learns their alignment).
   - **Moderator timing**: Host sees the result badge immediately and silently gives thumbs-down (*Mafia*) or thumbs-up (*Not Mafia*).

| Scenario | Bodyguard | Doctor | Attack(s) | Result |
| --- | --- | --- | --- | --- |
| Mafia hits Alice; Doctor saves Alice | — | Alice | Mafia → Alice | **No death** (`wasSaved: true`) |
| Mafia hits Alice; Bodyguard guards Alice | Alice | — | Mafia → Alice | **Bodyguard dies**, Alice lives |
| Mafia hits Alice; Bodyguard guards Alice; Doctor saves Bodyguard | Alice | Bodyguard | Mafia → Alice | **No death** (`wasSaved: true`) |
| Mafia hits Alice; Bodyguard guards Alice; Doctor saves Alice | Alice | Alice | Mafia → Alice | **Default**: Bodyguard dies, Alice lives *(Alt toggle: No death)* |
| Mafia hits Bodyguard; Bodyguard guards Alice | Alice | — | Mafia → Bodyguard | **Bodyguard dies**, Alice lives |
| Mafia & Vigilante both hit Alice; Bodyguard guards Alice | Alice | — | Both → Alice | **Bodyguard dies**, Alice lives |
| Mafia hits Alice; Vigilante hits Bob; Doctor saves Alice | — | Alice | Mafia → Alice, Vig → Bob | **Bob dies**, Alice lives |
| Vigilante hits Alice; Doctor saves Alice | — | Alice | Vig → Alice | **No death** (`wasSaved: true`) |

> **Privacy note for `DaySummary`:** Only announce `killedPlayers` (or *"No one died last night"*). **Never** disclose *why* someone survived (`wasSaved` stays hidden until the post-game **Match Timeline** / **Stats** screen).

### 2.6 Day Voting Rules

- **Open Verbal Tally (Default)**: Group debates aloud; phone holder records votes per living player (with explicit **Confirm** button).
- **Secret Pass & Play Ballot (Optional — Phase 2)**: Uses the same `Handoff → Hold to Reveal` gate so players cast secret Day votes on the phone.
- **Skip Vote**: Enabled by default; if *Skip* receives a strict plurality, nobody is eliminated.
- **Day 1 No-Lynch (Optional toggle)**: Skip voting automatically on Day 1 or show a reminder banner.
- **Tie Handling**:
  - **Default**: **Runoff Revote** containing only tied candidates (optional short 30s defense timer). If tied a second time → **No elimination**.
  - **Alternative toggle**: Immediate **No elimination** on first tie.
- **Last Words Timer (Optional)**: 30s countdown before transitioning back to Night after a Day elimination.

---

## 3. Role Roster, Constraints & Default Balance

### 3.1 Role Roster & Constraints

| Role | Team | Night Action | Self-Target | Consecutive Same Target | Notes / Constraints |
| --- | --- | --- | --- | --- | --- |
| **Villager** | Town | None (dummy turn in Pass & Play) | — | — | Core |
| **Mafia** | Mafia | Eliminate 1 player (consensus) | No | N/A | Core · Sees living teammates & live Night vote picks |
| **Doctor** | Town | Save 1 player from night kill | Yes (default) | **No** (default, configurable) | Core · Last-night target disabled & noted in UI |
| **Detective** | Town | Investigate 1 player (*Mafia* / *Not Mafia*) | No | No (can't re-check already investigated) | Core · Past results saved in Private Notebook |
| **Jester** | Solo | None (dummy turn in Pass & Play) | — | — | Optional · Wins on Day vote-out; appears *Not Mafia* to Detective |
| **Vigilante** | Town | Optional kill (1 bullet by default) | No | N/A | Optional · `vigilanteAmmo` (default 1); optional *Guilt* toggle |
| **Bodyguard** | Town | Guard 1 player (absorbs night kill) | No | **No** (default, configurable) | Optional · Intercepts all night kills by default |
| **Judge** | Town | None (dummy turn at night) · Once/game post-vote Day verdict | No | — | Optional · Picks 1 player after Day vote: Mafia dies (Judge stays hidden), else Judge dies; becomes normal civilian once used |

### 3.2 Default Role Balance Table (Powers Setup Balance Indicator)

| Players | Mafia | Doctor | Detective | Optional Specials Suggested | Villagers |
| :---: | :---: | :---: | :---: | --- | :---: |
| **4** | 1 | 1 | 0–1 | None | 1–2 |
| **5–6** | 1 | 1 | 1 | Optional Jester (at 6) | 2–3 |
| **7–8** | 2 | 1 | 1 | +1 (Jester / Bodyguard / Vigilante) | 2–4 |
| **9–10** | 2 | 1 | 1 | +1–2 specials | 3–5 |
| **11–13** | 3 | 1 | 1 | +2 specials | 4–6 |
| **14–16** | 4 | 1 | 1 | +2–3 specials | 5–8 |

- Setup shows a live **Balance Gauge** (`Favors Town` / `Balanced` / `Favors Mafia`) computed by `BalanceCalculator` from team sizes and special-role weights.
- **Guardrail**: Block starting a match if `Mafia == 0` or `Mafia >= Non-Mafia` (instant-win invalid setup).

---

## 4. Screen Flow, Privacy Safeguards & UX Details

### 4.1 Screen Inventory

1. **Home Screen** — Noir title crest, `New Game`, `Quick Resume` (shown only when a valid saved match exists), `Rules` (searchable role cards & quick guide), `Settings` (SFX, haptics, release-to-hide, screen dim during night, accessibility).
2. **Setup Screen**:
   - **Quick Start (Recommended)** one-tap preset for current player count.
   - Player roster editor (add/reorder/delete; **saved player groups** like *"Roommates"* / *"Family"*).
   - Input validation: trimmed non-empty names, **case-insensitive duplicate check**, max length (e.g., 16 chars) so cards never overflow.
   - Mode selector (`Pass & Play` vs. `Human Moderator`), role toggles + Balance Gauge, timers (`Discussion`, `Voting`, `Last Words`), and collapsible **House Rules** drawer (Night 1 kill, Doctor consecutive self-save, Doctor-first vs. Bodyguard-first, Vigilante guilt, Jester continue toggle, Secret ballot, Mafia tie-breaker, Reveal role on death, Day 1 no-lynch).
   - Gentle inline banner on start: *"Tip: Enable Do Not Disturb so banners don't interrupt private turns."*
3. **Pass-and-Hold Handoff Screen** (used before *every* private screen):
   - Neutral dark screen: *"Pass phone to **[Player Name]**"* + bold **"Are you [Player Name]?"** check.
   - **600ms radial press-and-hold** button to unlock (prevents accidental taps while passing).
   - Optional **Hold-to-View / Release-to-Hide** toggle in Settings (for maximum anti-peek groups).
   - Neutral identical haptic tick on reveal & hide (same for every role).
4. **Role Reveal Card** — 3D card-flip animation showing custom SVG silhouette, role name, alignment badge, concise 1-line objective, and (for Mafia) teammate names. Explicit button: *"Got it — Hide & Pass"*.
5. **Night Turn Screen — Pass & Play (`night_pass_screen.dart`)**:
   - Iterates living players strictly in **physical seating order**.
   - **Identical-UI Dummy Turns (Phase 1 MVP requirement!)**: Villagers, Jesters, and spent Vigilantes see the **exact same layout** (player target grid, neutral instruction such as *"Choose a player to keep watch over tonight"* or *"Tap a player to complete your night check"*, and **same `Confirm` button position/tap count**) so observers **cannot deduce roles from timing, tap sounds, screen glow, or button clicks**.
   - **Private Player Notebook** collapsible/inline bar inside the unlocked turn:
     - *Detective*: Prior investigation results (`Night 1: Alex — Not Mafia`).
     - *Mafia*: Teammates + current Night picks.
     - *Doctor / Bodyguard*: Last night's locked target.
     - *Vigilante*: Remaining bullets (`1 / 1` or `0 / 1`).
   - Detective displays instant alignment card right after tapping `Confirm`, then *"Hide & Pass"*.
   - **Zero role-distinct SFX or haptics** during any Night turn.
6. **Night Turn Screen — Human Moderator (`night_moderator_screen.dart`)**:
   - Single structured checklist stepping through living roles in **canonical role order**.
   - Quick target selectors with **Undo / Edit** on any step before final `Resolve Night` confirmation.
7. **Day Summary Screen** — Dramatic fade-in revealing who died (with rotating **Noir flavor one-liners** for killed vs. peaceful nights) and optional role badge (respecting `revealRoleOnDeath`).
8. **Discussion Screen** — Large readable countdown timer (`play / pause / +30s / End Early`), quick button to open **Alive / Dead Roster Sheet** (never leaks hidden roles), and gentle audio chime at `0:30` and `0:00`.
9. **Voting Screen** — Open tally list (with `Confirm Elimination` dialog), `Skip Vote`, automatic `Runoff Revote` handling on ties, optional `Last Words` timer, optional Secret Ballot flow (Phase 2).
10. **Victory Screen** — Winning faction banner, full role reveal table, quick match stats (nights survived, saves, kills, investigations), collapsible **Match Timeline / Event Log** (`Night 1 → Day 1 → …`), and `Play Again` (retains players & presets).

### 4.2 Hard Privacy, Lifecycle & Mistap Safeguards

- **Navigation lock (`PopScope` + iOS swipe-back disabled)**: Block hardware Back and edge-swipe gestures on all active-match and private screens so nobody accidentally backs into a previous player's secret screen or exits the match.
- **App-switcher & screenshot protection**:
  - Android: `FLAG_SECURE` window flag while on private screens (Role Reveal / Night Turn).
  - iOS & Android: `PrivacyBlurOverlay` listens to `AppLifecycleState.inactive` / `paused` and immediately covers the screen with a dark Noir shield so task-switcher thumbnails never leak a role card.
- **Wake lock**: `wakelock_plus` keeps the screen awake throughout an active game (released automatically on Victory / Home).
- **Mid-game recovery & editing**:
  - Explicit `Confirm` step on Night targets and Day eliminations.
  - Moderator **Undo / Edit** before committing Night or Vote.
  - Pause Menu (gear icon on non-private Day/Discussion screens): **Remove / Skip departed player**, **Restart Match**, **Exit to Home** (auto-saved for `Quick Resume`).

---

## 5. Tech Stack & Architecture

### 5.1 Pinned Flutter Packages

| Concern | Package / Approach | Notes |
| --- | --- | --- |
| **State management** | `flutter_riverpod` | `Notifier` wrapping pure-Dart `GameEngine` |
| **Navigation** | `go_router` | Route guards + disable interactive pop on private routes |
| **Persistence** | `shared_preferences` | JSON-encoded `GameState` + `schemaVersion` + player groups + settings (graceful fallback on corrupted/old schema) |
| **Value equality / Serialization** | `equatable` (or `freezed` + `json_serializable`) | Immutable models + verified JSON round-trip |
| **Audio** | `audioplayers` | Configure iOS `AudioContext` for silent-switch respect; bundled short SFX assets |
| **Optional TTS (Phase 2)** | `flutter_tts` | Disabled by default; optional Moderator / eyes-closed voice cue |
| **Animations** | `AnimationController` + `flutter_animate` | 3D card flips, radial hold progress, dim fades |
| **Fonts** | **Locally bundled `.ttf`/`.otf`** in `assets/fonts/` | **Do NOT use runtime `google_fonts` fetching** (breaks offline-first!) |
| **SVG Artwork** | `flutter_svg` | Minimal Noir role silhouettes |
| **Keep Screen Awake** | `wakelock_plus` | Enabled during active match; disabled on Home/Victory |
| **Lints** | `flutter_lints` (`analysis_options.yaml`) | Strict static checks |
| **Release Icons / Splash** | `flutter_launcher_icons`, `flutter_native_splash` | Dev dependencies for Phase 3 |

### 5.2 Key Engineering Rules

1. **Pure Dart Domain & Engine**: Zero `package:flutter/...` imports inside `lib/engine/` or `lib/models/`. Every rule, consensus tie-breaker, win check, and truth-table case runs in plain Dart unit tests in milliseconds.
2. **Timestamp-Based Countdown Timer**: Store `phaseEndsAt` (UTC epoch ms) and `remainingWhenPaused` (Duration) — **never** rely on decrementing a tick counter or writing to `shared_preferences` every second. Recalculate remaining time on `AppLifecycleState.resumed`.
3. **Event-Sourced Match History**: Append structured `GameEvent` records (night kill, save, bodyguard sacrifice, investigation, vote elimination, player removed) as the game progresses. Derive **Match Stats** and the **Victory Timeline** cleanly from `GameState.events`.
4. **Portrait Lock & Safe Area**: Call `SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp])` in `main.dart` and wrap screens with `SafeArea`.
5. **Corrupt Save Safety**: Wrap `shared_preferences` JSON decoding in a version check (`schemaVersion`) and `try/catch`; if incompatible or corrupted, safely hide `Quick Resume` instead of crashing on launch.

### 5.3 Folder Structure

```text
mafia_pass_and_play/
├── analysis_options.yaml          # flutter_lints strict rules
├── pubspec.yaml                   # Bundles assets/fonts, assets/svg, assets/audio
├── assets/
│   ├── fonts/                     # Bundled PlayfairDisplay & Inter (.ttf)
│   ├── svg/                       # villager, mafia, doctor, detective,
│   │                              # jester, vigilante, bodyguard, card_back
│   └── audio/                     # night_chime, morning_bell, timer_warn,
│                                  # card_flip, gavel, noir_ambience_loop
├── lib/
│   ├── main.dart                  # Portrait lock, ProviderScope, lifecycle init
│   ├── app.dart                   # Theme, GoRouter, PrivacyBlurOverlay host
│   ├── theme/
│   │   ├── app_colors.dart        # Palette tokens + WCAG-safe text variants
│   │   └── noir_theme.dart        # ThemeData, typography scale, component styles
│   ├── models/                    # Pure Dart (immutable + JSON + schemaVersion)
│   │   ├── player.dart
│   │   ├── role.dart              # Role enum, team, metadata, constraints
│   │   ├── game_config.dart       # Mode, timers, house-rule toggles, presets
│   │   ├── night_action.dart
│   │   ├── night_result.dart      # killedPlayers, detectiveReport, internal stats
│   │   ├── game_event.dart        # Timeline events powering stats & replay
│   │   ├── player_group.dart      # Saved player name presets
│   │   └── game_state.dart        # Full serializable match state + schemaVersion
│   ├── engine/                    # Pure Dart (ZERO Flutter imports)
│   │   ├── game_engine.dart       # State transitions & validation
│   │   ├── role_distributor.dart  # Shuffling & valid role assignment
│   │   ├── balance_calculator.dart# Team balance score & setup validation
│   │   ├── night_resolver.dart    # Consensus + truth-table resolution
│   │   └── win_checker.dart       # Town / Mafia (non-Mafia parity) / Jester / Draw
│   ├── providers/
│   │   ├── game_provider.dart     # Riverpod Notifier wrapping GameEngine
│   │   └── settings_provider.dart # SFX, haptics, release-to-hide, dim mode
│   ├── services/
│   │   ├── storage_service.dart   # shared_preferences JSON persistence
│   │   ├── audio_service.dart     # audioplayers + iOS AudioContext (+ Phase 2 TTS)
│   │   └── privacy_service.dart   # Android FLAG_SECURE channel + wakelock_plus
│   ├── screens/
│   │   ├── home_screen.dart
│   │   ├── rules_screen.dart
│   │   ├── settings_screen.dart
│   │   ├── setup_screen.dart
│   │   ├── handoff_screen.dart    # Press-and-hold privacy gate
│   │   ├── role_reveal_screen.dart
│   │   ├── night_pass_screen.dart # Seating-order turns + dummy UI + notebook
│   │   ├── night_moderator_screen.dart
│   │   ├── day_summary_screen.dart
│   │   ├── discussion_screen.dart
│   │   ├── voting_screen.dart
│   │   └── victory_screen.dart
│   └── widgets/
│       ├── role_card.dart         # 3D flip animation widget
│       ├── hold_to_reveal.dart    # Radial press-and-hold (+ release-to-hide)
│       ├── countdown_timer.dart   # Timestamp-driven timer widget
│       ├── privacy_blur_overlay.dart
│       ├── player_roster_sheet.dart
│       ├── event_timeline.dart
│       └── confirm_action_dialog.dart
└── test/
    ├── engine/
    │   ├── night_resolver_test.dart
    │   ├── win_checker_test.dart
    │   ├── balance_calculator_test.dart
    │   └── role_distributor_test.dart
    ├── models/
    │   └── game_state_serialization_test.dart
    └── widgets/
        ├── hold_to_reveal_test.dart
        └── privacy_pop_scope_test.dart
```

---

## 6. Visual Design System & Accessibility

| Token | Hex | Usage | Contrast Note |
| --- | --- | --- | --- |
| **Obsidian Background** | `#0D0D12` | App background, Night screens | Reduces OLED glare & face reflection in dim rooms |
| **Surface / Card** | `#16161F` | Role cards, sheets, buttons | Subtle border `#262636` |
| **Crimson Fill (Primary)** | `#C82333` | Primary destructive/action buttons | Pair with `#F2F0EB` text (~4.9:1 ✓) |
| **Crimson Text Accent** | `#E54857` | Inline danger text, Mafia badges, errors | Lighter variant for WCAG AA readability on `#16161F` (avoid raw `#C82333` text on dark cards!) |
| **Antique Gold (Secondary)** | `#D4AF37` | Prestige accents, Town badges, timers | High contrast on `#0D0D12` & `#16161F` |
| **Text Primary** | `#F2F0EB` | Main copy, titles | Warm off-white avoids harsh glare |
| **Text Muted** | `#9A98A6` | Secondary metadata, hints | Clear readability on `#0D0D12` (~6.8:1 ✓) |

- **Typography Rules**:
  - *Playfair Display* (bundled `.ttf`): **Headings & role names ≥20sp only** (decorative serif loses legibility at small sizes in dim rooms).
  - *Inter* (bundled `.ttf`): All body copy, player grids, buttons, notebooks, and countdown timers (`tabularFigures` enabled so timers never jitter horizontally).
- **Accessibility & Ergonomics**:
  - Minimum `48×48dp` touch targets everywhere.
  - Never rely on color alone — always pair color with **icon + text label**.
  - Add `Semantics` labels for key actions and cards; avoid fixed card heights so larger OS font scales (`MediaQuery.textScaler`) expand cleanly without overflow.
  - Smooth dark-to-dark transitions (never flash bright white frames between Night and Day).

---

## 7. Phased Roadmap, Test Matrix & Release Plan

Realistic part-time hobby cadence (~**6–8 weeks** across 3 milestones):

### Milestone 1 — Safe Core Engine & Playable MVP (Weeks 1–3)
- Scaffold Flutter app (`analysis_options.yaml`, portrait lock, bundled fonts, `noir_theme.dart`).
- Build pure-Dart `lib/models/` + `lib/engine/` (core 4 roles: **Mafia, Villager, Doctor, Detective**) with `schemaVersion`.
- Implement **unit test suite** (`night_resolver_test`, `win_checker_test`, `role_distributor_test`, `game_state_serialization_test`).
- Build MVP screens with **all Phase 1 privacy essentials included from day one**:
  - `Home` → `Setup` (name validation, Quick Start) → `Handoff` (press-and-hold + `PopScope` + `PrivacyBlurOverlay` + `wakelock_plus`) → `RoleReveal` → `NightPassScreen` (**seating-order turns + identical-UI dummy turns + Private Notebook**) → `DaySummary` → `Discussion` (timestamp timer + Roster Sheet) → `Voting` (Skip, Runoff Revote, Confirm) → `Victory` (role reveal + Timeline).
- Build minimal `Rules` & `Settings` screens.

### Milestone 2 — Special Roles, Moderator Mode & Polish (Weeks 4–6)
- Add **Jester**, **Vigilante**, and **Bodyguard** + all configurable House Rules & Balance Gauge.
- Build **Human Moderator** Night screen with Undo/Edit support.
- Add **saved player groups**, mid-game Remove/Skip player, optional **Secret Ballot Day Vote**, and **Release-to-Hide** mode.
- Add final 8 SVG silhouettes, 3D card-flip polish, rotating Noir Day-Summary flavor lines, bundled `audioplayers` SFX (with iOS `AudioContext`), and optional `flutter_tts` toggle.
- Add widget tests (`hold_to_reveal_test.dart`, `privacy_pop_scope_test.dart`).

### Milestone 3 — Playtesting & Release Prep (Weeks 7–8)
- Run **airplane-mode test** (verifies bundled fonts & 100% offline reliability).
- Playtest with **5–10 friends in a real dim room** (verify handoff speed, screen glare, accidental peeks, tap timing neutrality, and timer readability).
- Tune timer defaults, tie-breaker UX, and night prompt wording based on playtest notes.
- Generate app icon & splash screen (`flutter_launcher_icons`, `flutter_native_splash`).
- **Release Builds (64-bit mobile only)**:
  - **Android APK (`arm64-v8a` only, ~18 MB)**: `flutter build apk --release --target-platform android-arm64`
  - **Android Play Store Bundle (`arm64-v8a` only)**: `flutter build appbundle --release --target-platform android-arm64`
  - **iOS (`arm64`, iOS 15.0+)**: `flutter build ipa --release` — requires **macOS + Xcode** (since development is on Windows, use **Codemagic** or a **GitHub Actions `macos-latest` runner**, or access to a Mac).
  - Draft simple one-page Privacy Policy (zero data collected → straightforward Play Data Safety & App Store Nutrition Label).

### Core Automated Test Matrix (`flutter test`)
- **Night Truth Table**: Every row from Section 2.5 (both *Bodyguard-first* and *Doctor-first* toggles).
- **Multi-Mafia Consensus**: Unanimous, majority, 2-way/3-way tie with deterministic seeded RNG, Godfather override.
- **Win Checker**: Town win, Mafia parity with Jester alive (does **not** end prematurely), Jester immediate override vs. continue toggle, simultaneous Town+Mafia kill tie.
- **Cooldowns & Constraints**: Doctor consecutive self-save lock, Detective no re-investigate, Vigilante ammo depletion + optional guilt suicide, Night 1 no-kill toggle.
- **Serialization**: Full `GameState` round-trip JSON encode/decode + graceful fallback on mismatched `schemaVersion` or malformed JSON.
- **Widgets**: `HoldToReveal` completes only after hold duration and cancels on early release; `PopScope` blocks back navigation during active private screens.
