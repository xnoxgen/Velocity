# Velocity

A high-performance, offline-first personal productivity & fitness app styled in a **Black & Gold** aesthetic (`#090909` / `#121212` / `#D4AF37`). Velocity combines a full training & nutrition suite (powered by GymMane), rich-text notes & smart reminders, an event calendar with alarms, a daily step tracker, and native Rust acceleration via `flutter_rust_bridge`.

Works **100% offline** with local persistence, zero accounts, and zero cloud dependencies.

---

## Modules & Features

### 1. Notes & Smart Reminders
- **Rich Text Editor**: Powered by `flutter_quill` with a horizontally scrollable formatting toolbar (bold, italic, underline, strikethrough, text/highlight colors, font sizes, bullet/numbered/check lists, indentation, alignment, undo/redo, clear formatting, dividers, and links) with full Delta JSON persistence.
- **Customizable Labels**: Dedicated Notes Settings to create, edit, recolor, and delete labels (with duplicate prevention), multi-label chips on notes, live search + label filtering, and non-destructive label deletion.
- **Reliable Local Reminders**: Scheduled Android notifications via `flutter_local_notifications` and `timezone` (channel `project_toji_reminders`), single-selection advance alert options (At time, 5m / 10m / 15m before, Custom), stable notification IDs, Android 13+ `POST_NOTIFICATIONS` and exact-alarm (`SCHEDULE_EXACT_ALARM`) handling, permission status view, and reboot persistence.

### 2. Calendar & Event Alarms
- Dedicated **Calendar** tab for important dates, recurring yearly events, category filtering, and scheduled alarm notifications persisted locally.

### 3. Gym & Nutrition (Black & Gold GymMane Integration)
- **Today Dashboard & Day-Wise Routine**: Pre-seeded Mon–Sat split (Legs, Chest, Shoulders, Back, Biceps & Triceps, Cardio) + Sunday Rest, with per-date exercise checkboxes, additional activities, daily progress bars, and completion/rest toggles.
- **Interactive Body Map & Exercise Library**: Selectable front/back muscle map, searchable exercise catalog with muscle/equipment/difficulty filters, exercise details, animations, custom exercises, and history.
- **Workout Tracking & Routines**: Live sessions with warm-up/drop/failure/rest-pause/cluster sets, RPE/RIR, supersets, plate calculator, rest timer, routine builder, weekly schedules, deload/light sessions, and progression tracking.
- **Progress & Training Journal**: Volume, PRs, estimated 1RM, strength charts, activity heatmap, streaks, bodyweight & measurements, progress photos, and workout journal entries.
- **Nutrition**: Daily calories/macros, food library, custom foods, meals, water & supplement tracking, meal plans, and food-sticker cutouts accelerated in Rust.
- **Data & Tools**: Calculators, awards, CSV export, and ZIP backup/restore.

### 4. Daily Step Tracker
- Dedicated **Steps** tab with Android activity/Health Connect permission prompts, step goal tracking, streak calculation, and **Daily / Weekly / Monthly / Yearly** step charts.

### 5. Android Home-Screen Widgets & Visuals
- Three native Android widgets (`Quick Glance`, `Daily Overview`, `Dashboard`) synced safely via debounced & deduplicated `home_widget` updates.
- Animated Black & Gold ambient background across **Notes**, **Calendar**, **Gym**, and **Steps**.

---

## Performance & Rust Acceleration

CPU-heavy food-sticker cutout and image processing (`lib/gym/services/sticker_cutout.dart`) is offloaded to a safe-Rust crate (`project_toji_rust`) using [`flutter_rust_bridge 2.13.0`](https://github.com/fzyzcjy/flutter_rust_bridge):

- **Crate layout**: `project_toji/rust/` (`src/api/sticker.rs`, `src/calculations/sticker_ops.rs`) with `#[forbid(unsafe_code)]` on all handwritten modules and unwinding preserved for safe FFI panic handling.
- **Operations**: YCbCr conversion, Sobel edge detection, branch-free separable box blur, `O(border)` median selection, `u32`-queue BFS flood fill, in-place mask inversion, `morph_open`, `keep_main`, `fill_holes`, Chamfer distance transform, alpha-ring compositing, and tap-to-select region growing.
- **Android ABIs**: Cross-compiled into `project_toji/android/app/src/main/jniLibs/<abi>/libproject_toji_rust.so` (`arm64-v8a`, `armeabi-v7a`, `x86_64`), with 16 KB ELF page-size alignment (`0x4000`) on 64-bit targets.
- **Automatic fallback**: Falls back cleanly to Dart in headless unit tests and Web builds when `RustLib.init()` is not active.
- **Additional optimizations**: Binary-search `_lowerBound` (`O(n log n)`) replacing `O(n²)` `indexOf` in the activity heatmap, plus debounced/deduplicated home-widget IPC sync.

| Benchmark | Dart | Rust (Release) | Result |
|---|---:|---:|---|
| `cutoutMask` (`512×512`) | 87.24 ms (debug JIT, 10-run) | 16.99–20.43 ms pure / 25.86 ms FFI sync | 0 / 262,144 bytes differ |
| `cutoutMask` (`900×900`) | 242.99 ms (debug JIT, 10-run) | 40.99 ms pure / 72.30 ms FFI async | 0 / 810,000 bytes differ |
| Heatmap `1825` days | 3.336 ms (`O(n²)`) | 0.630 ms (`_lowerBound` in Dart) | **5.3× faster** |

---

## Download APK

Pre-compiled Android release APKs (including all 3 Rust ABIs) are published on **GitHub Releases**:
- **Latest Release**: [Velocity Releases](https://github.com/xnoxgen/Velocity/releases/latest)
- Package ID: `com.kavya.project_toji` (supports `arm64-v8a`, `armeabi-v7a`, `x86_64`, Android 16 / 16 KB page-size ready)

---

## Getting Started

### Prerequisites
- [Flutter SDK](https://flutter.dev/docs/get-started/install) (v3.47+ / Dart 3.13+)
- Android SDK & NDK `28.2.13676358` (for Android builds)
- *(Optional)* [Rust toolchain](https://rustup.rs/) with targets `aarch64-linux-android`, `armv7-linux-androideabi`, `x86_64-linux-android` to rebuild `project_toji_rust` (pre-built `.so` libs are included in `jniLibs/`, and Gradle skips rebuilding when `cargo` is not installed).

### Build & Run

```bash
git clone https://github.com/xnoxgen/Velocity.git
cd Velocity/project_toji

flutter pub get
flutter run          # Android / Desktop
flutter run -d edge  # Web (uses Dart fallback for sticker cutouts)
```

### Tests & Release Build

```bash
# Rust crate tests
cd rust && cargo test --release && cd ..

# Flutter analysis & tests
flutter analyze
flutter test

# Build release APK (automatically rebuilds Rust .so if cargo is installed & sources changed)
flutter build apk --release
```

---

## License

Distributed under the MIT License. See [`LICENSE`](LICENSE) for more information.
