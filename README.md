# Install Rust and Slint for Android Development (Windows)

# Rust-only Android and Windows apps (Slint) - one-click setup for Windows

Batch scripts that set up **Rust + Android + Slint** on Windows 10/11 and build a sample app:
a Windows `.exe` **and** an Android `.apk` from the **same Rust code**.
Everything is installed on **the drive you choose** (for example `D:\Rust` and `D:\RUST_APPS`), so `C:` stays free.

> **Status:** tested step by step on one Windows 10 PC. It has not been tested end to end on a clean machine.
> Please open an issue if something fails.

## Who is this for?

Rust learners and developers who want to build Windows and Android apps **using only Rust** -
with no Kotlin, no Java and no Gradle project to learn alongside it.

## Why Rust-only? (compared with a Kotlin + Rust app)

There are two common ways to use Rust on Android:

- **A. Rust-only app (this repo):** the whole app, including the UI, is written in Rust (UI with [Slint](https://slint.dev)).
  `cargo-apk` builds and signs the APK straight from the Rust project.
- **B. Kotlin/Java app that calls Rust:** the app and its screens are written in Kotlin or Java in Android Studio.
  Rust is compiled into a library (`.so`, usually with `cargo-ndk`) that Kotlin calls through JNI or UniFFI.

| | **A. Rust-only (this repo)** | **B. Kotlin/Java + Rust library** |
|---|---|---|
| Languages to learn | Rust (plus Slint's small UI language) | Rust **and** Kotlin/Java, plus JNI/UniFFI |
| Build tools | `cargo` and `cargo-apk` | Cargo, `cargo-ndk`, Gradle and Android Studio |
| Project structure | One project, one `Cargo.toml` | Two projects (Android app + Rust crate) wired together |
| Windows version of the same app | Yes - the same code builds an `.exe` | No - the Kotlin UI is Android only |
| Passing data between languages | Not needed | Needed (bindings, type conversion) |
| Debugging | One language, one toolchain | Two languages, two debuggers |
| Good for | Learning Rust, small apps, tools, prototypes, cross-platform UIs | Existing Android apps, Android-only features, production apps |
| Android features (camera, notifications, Bluetooth, ...) | Harder - fewer ready-made Rust libraries | Easy - use the normal Android APIs from Kotlin |
| Community help | Smaller (Slint Android support is newer) | Very large |

### Advantages of this setup

1. **Learn one language.** You study only Rust.
2. **Simpler project.** No Gradle, no JNI, no bindings to maintain.
3. **One codebase, two platforms.** The sample builds a Windows `.exe` and an Android `.apk` from the same source.
4. **Easy to test on the PC first.** Run the desktop version, then build the APK when it works.
5. **Beginner friendly.** Fewer moving parts means fewer confusing errors.

### When to choose Kotlin + Rust instead

- You already have a Kotlin/Java app and want to add fast or shared Rust code.
- You need many Android-only features (camera, notifications, Bluetooth, payments).
- You are building a production app that needs the full Android ecosystem.

This repo covers route A only.

## Quick start

1. Install the prerequisites below.
2. Click **Code -> Download ZIP** and extract it to a normal folder.
3. Right-click `Rust_Android_Setup_Combined_All_into_one.bat` -> **Properties** -> tick **Unblock** -> OK
   (or click "Run anyway" if Windows SmartScreen appears).
4. Double-click it and answer the questions. Press Enter at the first question to start from the beginning.
5. When it finishes, your files are in `<drive>:\RUST_APPS\output`.

To resume after an error, run it again and type the step number to start from.

## Prerequisites (the script only asks if you have them)

- Windows 10 or 11 with **winget** (App Installer)
- **Android Studio** with, in SDK Manager: SDK Platform 35, NDK (Side by side), Android SDK Build-Tools
  (used only for the SDK, NDK and Java tools - you do not write Kotlin)
- **Visual Studio Build Tools** with "Desktop development with C++" (MSVC x64/x86 and one Windows SDK;
  the Windows 11 SDK also works on Windows 10)
- About **8 GB free** on the drive you choose (the build alone needs 3-4 GB temporarily)
- Internet access to `index.crates.io` and `static.crates.io` (crates are cached afterwards, so later builds can run offline)

## What it does

| Step | Action |
|---|---|
| 00 | Checks prerequisites and asks for the install drive |
| 01 | Installs Ninja |
| 02 | Installs Python 3 |
| 03 | Sets `CARGO_HOME` and `RUSTUP_HOME` on your drive |
| 04 | Installs the Rust toolchain (minimal profile) |
| 05 | Writes `config.toml` and a `python3.exe` alias |
| 06 | Adds the `aarch64-linux-android` target |
| 07 | Installs `cargo-apk` and `slint-viewer` |
| 08 | Sets Android SDK/NDK/Java variables and PATH (PATH is backed up first) |
| 09 | Fixes paths and creates the debug keystore |
| 10 | Fetches crates (and patches Skia scripts if a project uses Skia) |
| 11 | Creates a sample Slint counter app if none exists, then builds the `.exe` and `.apk` |
| 12 | Optional: checks / installs VS Code and rust-analyzer |
| 13 | Optional: creates a Rust project on the Desktop and opens it in VS Code |
| Clean | Optional: deletes caches and temporary files to free disk space |

The combined file runs steps 00-11 in order, then asks about 12, 13 and the cleanup.
Every step skips what is already installed, so it is safe to run again.
The separate step files are included if you prefer to run them one by one; keep them in the same folder.

## Output

- Windows app: `<drive>:\RUST_APPS\output\slint_counter_desktop.exe`
- Android app: `<drive>:\RUST_APPS\output\slint_counter.apk` (signed with the debug keystore, for testing only)

The APK is for 64-bit ARM phones (`aarch64`).

## Saving disk space

Run `Clean_Rust_Space.bat` (or answer `y` to the cleanup question at the end).
It asks before deleting each item. Safe items are the unpacked crate sources, rustup temp files and
each project's `target` folder. Do not delete the crate cache if you want offline builds.

## Known issues

- **"Could not connect to server" for crates.io** - a firewall or VPN is blocking cargo.
  Allow `cargo.exe` (port 443) or the two hosts above, or copy `.cargo\registry` from another PC and build offline.
- **"Run 00 first" / config not found** - run the step from the same folder as `rust_setup_config.ps1`
  (a backup copy is kept in `%LOCALAPPDATA%\RustSetup`).
- **"Not enough space on the disk"** - free space on the chosen drive and run the failed step again.
- The scripts change your **user environment variables and PATH**. Read them before running;
  the old PATH is saved to `user_path_backup.txt`.

## Notes

- The sample app uses Slint's default renderer. The Skia patches in step 10 only apply to projects that use Skia.
- `cargo-apk` is deprecated upstream in favour of xbuild, but it still works for this setup.
- Not covered: the Kotlin/Java + Rust library route (`cargo-ndk`, UniFFI), Tauri and Flutter.

## License

MIT - see [LICENSE](LICENSE). Provided as is, without warranty.

Batch scripts that set up **Rust + Android + Slint** on Windows 10/11 and build a sample app
(a Windows `.exe` and an Android `.apk`). Rust, Cargo and the sample projects are installed on
**the drive you choose** (for example `D:\Rust` and `D:\RUST_APPS`), so your `C:` drive stays free.

> **Status:** tested step by step on one Windows 10 PC. It has not been tested end to end on a
> clean machine. Please open an issue if something fails.

## Quick start

1. Install the prerequisites below.
2. Click **Code -> Download ZIP** and extract it to a normal folder.
3. Right-click `Rust_Android_Setup_Combined_All_into_one.bat` -> **Properties** -> tick **Unblock** -> OK
   (or click "Run anyway" if Windows SmartScreen appears).
4. Double-click it and answer the questions. Press Enter at the first question to start from the beginning.
5. When it finishes, your files are in `<drive>:\RUST_APPS\output`.

To resume after an error, run it again and type the step number to start from.

## Prerequisites (the script only asks if you have them)

- Windows 10 or 11 with **winget** (App Installer)
- **Android Studio** with, in SDK Manager: SDK Platform 35, NDK (Side by side), Android SDK Build-Tools
- **Visual Studio Build Tools** with "Desktop development with C++" (MSVC x64/x86 and one Windows SDK;
  the Windows 11 SDK also works on Windows 10)
- About **8 GB free** on the drive you choose (the build alone needs 3-4 GB temporarily)
- Internet access to `index.crates.io` and `static.crates.io` (crates are cached afterwards, so later builds can run offline)

## What it does

| Step | Action |
|---|---|
| 00 | Checks prerequisites and asks for the install drive |
| 01 | Installs Ninja |
| 02 | Installs Python 3 |
| 03 | Sets `CARGO_HOME` and `RUSTUP_HOME` on your drive |
| 04 | Installs the Rust toolchain (minimal profile) |
| 05 | Writes `config.toml` and a `python3.exe` alias |
| 06 | Adds the `aarch64-linux-android` target |
| 07 | Installs `cargo-apk` and `slint-viewer` |
| 08 | Sets Android SDK/NDK/Java variables and PATH (PATH is backed up first) |
| 09 | Fixes paths and creates the debug keystore |
| 10 | Fetches crates (and patches Skia scripts if a project uses Skia) |
| 11 | Creates a sample Slint counter app if none exists, then builds the `.exe` and `.apk` |
| 12 | Optional: checks / installs VS Code and rust-analyzer |
| 13 | Optional: creates a Rust project on the Desktop and opens it in VS Code |
| Clean | Optional: deletes caches and temporary files to free disk space |

The combined file runs steps 00-11 in order, then asks about 12, 13 and the cleanup.
Every step skips what is already installed, so it is safe to run again.
The separate step files are included if you prefer to run them one by one;
keep them in the same folder as each other.

## Output

- Windows app: `<drive>:\RUST_APPS\output\slint_counter_desktop.exe`
- Android app: `<drive>:\RUST_APPS\output\slint_counter.apk` (signed with the debug keystore, for testing only)

The APK is for 64-bit ARM phones (`aarch64`).

## Saving disk space

Run `Clean_Rust_Space.bat` (or answer `y` to the cleanup question at the end).
It asks before deleting each item. Safe items are the unpacked crate sources, rustup temp files and
each project's `target` folder. Do not delete the crate cache if you want offline builds.

## Known issues

- **"Could not connect to server" for crates.io** - a firewall or VPN is blocking cargo.
  Allow `cargo.exe` (port 443) or the two hosts above, or copy `.cargo\registry` from another PC and build offline.
- **"Run 00 first" / config not found** - run the step from the same folder as `rust_setup_config.ps1`
  (a backup copy is kept in `%LOCALAPPDATA%\RustSetup`).
- **"Not enough space on the disk"** - free space on the chosen drive and run the failed step again.
- The scripts change your **user environment variables and PATH**. Read them before running;
  the old PATH is saved to `user_path_backup.txt`.

## Notes

The sample app uses Slint's default renderer. The Skia patches in step 10 only apply to projects that use Skia.
`cargo-apk` is deprecated upstream in favour of xbuild, but it still works for this setup.

## License

MIT - see [LICENSE](LICENSE). Provided as is, without warranty.
