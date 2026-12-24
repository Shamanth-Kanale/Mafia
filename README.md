<p align="center">
  <img src="assets/app_icon.png" alt="Mafia Pass & Play App Icon" width="128" />
</p>

<h1 align="center">Mafia — Pass & Play (Noir Edition)</h1>

<p align="center">
  A <strong>100% offline, single-device Pass &amp; Play</strong> Mafia social deduction game built with Flutter.<br />
  One shared smartphone • Zero ads • Zero tracking • Zero servers required.
</p>

<p align="center">
  <a href="https://github.com/Shamanth-Kanale/Mafia/releases/latest"><strong>Download Latest Android APK (v1.0.0)</strong></a> ·
  <a href="BLUEPRINT.md">Read the Blueprint</a>
</p>

---

## Download

- **Android (64-bit `arm64-v8a`, Android 7.0+):** Download `Mafia_1-0-0.apk` (~18.3 MB) from the [Releases](https://github.com/Shamanth-Kanale/Mafia/releases/latest) page and install it directly.
- **iOS (64-bit `arm64`, iOS 15.0+):** An `ios/` project is included in the repository; signed `.ipa` / TestFlight distribution requires macOS + Xcode (or a cloud Mac runner such as Codemagic or GitHub Actions).

## Features

- **100% Offline Pass & Play:** Pass one phone around the circle — works in airplane mode with zero accounts or internet required.
- **Two Night Modes:**
  - **Auto-Narrated Pass & Play** (no moderator needed — every living player takes a turn in physical seating order).
  - **Human Moderator Mode** (one non-playing host runs the night checklist in canonical role order).
- **Built-in Anti-Leak Privacy Safeguards:**
  - Press-and-hold handoff gate (`600ms` radial progress) + *"Are you [Name]?"* confirmation.
  - Identical seating-order dummy turns, padded target grids (same tile count/height for every role), uniform `3s` minimum dwell timer, and matching 2-tap post-confirm step so observers cannot deduce roles from timing, tap counts, or screen glow.
  - Neutral/identical haptics, blocked Back button (`PopScope`), app-switcher privacy blur overlay, Android `FLAG_SECURE` on private turns, and wake lock during active matches.
  - Optional **Release-to-Hide** role cards and **Dim Night Turns** in Settings.
- **Quality of Life:** Saved player groups, customizable timers & house rules, Private Player Notebook, runoff revotes, optional secret ballot voting, mid-game player removal, Noir Day Summary flavor lines, and post-game Match Timeline & stats.
- **Player-Decided Role Counts:** Assign any number of Mafia and special roles (no forced balance restriction). Unassigned players automatically become **Civilians**.

## Roles

| Role | Team | Night / Day Ability |
| --- | --- | --- |
| **Civilian** | Town | Automatically assigned to remaining players; no night action (dummy turn in Pass & Play). |
| **Mafia** | Mafia | Sees teammates & live votes; collectively chooses a target each night. |
| **Doctor** | Town | Protects one player from elimination each night. |
| **Detective** | Town | Investigates one player per night (*Mafia* vs. *Not Mafia*). |
| **Bodyguard** | Town | Optional · Guards a player and takes the lethal hit in their place. |
| **Vigilante** | Town | Optional · One-shot night elimination (optional guilt rule). |
| **Jester** | Solo | Optional · Wins if voted out during the Day phase. |
| **Judge** | Town | Optional · Once per game after a Day vote, picks a player: if Mafia, they are eliminated and the Judge stays hidden; if wrong, the Judge is eliminated. |

## Development & Building

### Prerequisites
- Flutter SDK (stable channel)
- Android Studio / Android SDK (for Android builds; NDK `28.2.13676358` if prompted)

### Common Commands

```powershell
# Install dependencies
flutter pub get

# Static analysis & automated tests
flutter analyze --no-fatal-infos
flutter test

# Run locally in a browser
flutter run -d web-server --web-port=8080 --no-pub

# Build 64-bit Android release APK (~18 MB)
flutter build apk --release --target-platform android-arm64

# Build 64-bit Android Play Store bundle
flutter build appbundle --release --target-platform android-arm64
```

## Architecture & Docs

- [`BLUEPRINT.md`](BLUEPRINT.md) — Full product design, rules matrix, state machine, privacy architecture, and roadmap.
- `lib/models/` & `lib/engine/` — Pure-Dart immutable state, rule engine, Night resolution truth table, and win checker (zero Flutter UI imports).
- `lib/screens/` & `lib/widgets/` — Noir-themed Flutter UI, privacy gates, timers, and animations.
- `test/` — Unit and widget tests covering the Night truth table, Judge rules, win conditions, serialization, hold-to-reveal, and anti-leak UI parity.

## License

This project is licensed under the [MIT License](LICENSE).
