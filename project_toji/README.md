# Velocity (`project_toji`)

Offline-first Flutter application combining a Black & Gold Gym & Nutrition suite (GymMane), rich-text Notes & smart Reminders, Calendar event alarms, a Daily Step Tracker, Android home-screen widgets, and native Rust image-processing acceleration (`flutter_rust_bridge 2.13.0`).

For full feature documentation, benchmarks, and pre-built Android APK downloads, see the repository root [`README.md`](../README.md) and [GitHub Releases](https://github.com/xnoxgen/Velocity/releases/latest).

## Quick Commands

```bash
flutter pub get
flutter analyze
flutter test
cd rust && cargo test --release && cd ..
flutter build apk --release
```

## Rust Crate (`rust/`)

- `src/api/sticker.rs` — `flutter_rust_bridge` entry points (`sticker_cutout_mask_sync`, `sticker_draft_mask`, `sticker_process`, `sticker_render_masked`, `sticker_region_at`).
- `src/calculations/sticker_ops.rs` — safe-Rust sticker cutout & masking pipeline (`#[forbid(unsafe_code)]`).
- Regenerate bindings after editing `rust/src/api/`:
  ```bash
  flutter_rust_bridge_codegen generate
  ```
- Pre-built Android `.so` libraries (`arm64-v8a`, `armeabi-v7a`, `x86_64`, 16 KB aligned on 64-bit) live in `android/app/src/main/jniLibs/` and are rebuilt automatically by Gradle's `buildRustAndroid` task when `cargo` is installed and `rust/` changes.

## License

Distributed under the MIT License. See [`../LICENSE`](../LICENSE).
