# Project Setup

Use `project_setup/` to customize a new application from this starter. This project is Supabase-first, not the original STRV Firebase distribution template.

## Identity, icons and splash
1. Update `project_setup/lib/configuration.dart` with the desired app name, package ID and visual settings. This app was renamed to `보카 트레이너` / `io.github.uwaang.vocabtrainer`; the starter's generic `com.example.fluttertemplate` was only a placeholder.
2. Save a transparent 900 × 900 PNG at `project_setup/resources/icon.png` to generate icons.
3. Save a transparent 768 × 768 PNG at `project_setup/resources/splash.png` for splash art, with the visible area inside a circle.
4. From the repository root, run `make setup` and choose the relevant option.

The tool owns the generated icon and splash files. After changing native identity or resources, run `make gen`, `make analyze` and the platform builds relevant to your app.

## Private signing and distribution
The starter's GitHub Actions use synthetic, compile-only configuration. They do **not** publish signed production artifacts or provide store credentials.

For an actual Android release, generate a private keystore using `keytool`, for example:

```sh
keytool -genkeypair -v -keystore release.keystore -keyalg RSA -keysize 2048 -validity 20000 -storetype PKCS12 -alias YOUR_PRIVATE_ALIAS
```

Enter a private password interactively. `android/app/build.gradle` reads release signing from, in order:

1. `ANDROID_RELEASE_KEYSTORE_FILE`, `ANDROID_RELEASE_STORE_PASSWORD`, `ANDROID_RELEASE_KEY_ALIAS` and `ANDROID_RELEASE_KEY_PASSWORD` environment variables (intended for CI secrets);
2. the gitignored `android/extras/keystores/release.properties` with `storeFile`, `storePassword`, `keyAlias` and `keyPassword` (for local release builds).

Both are optional: without them, debug/profile builds and Gradle sync still work, and a release build stops at signing rather than silently using the public debug key. Compile-only CI writes a synthetic `release.properties` with `tool/prepare_native_ci.py`.

Never commit keystores, passwords, provisioning profiles, Google OAuth secrets, Apple private keys or any other signing material.

The inherited `extras/secrets` SOPS/age fixtures and Makefile decrypt/deploy commands have been removed. Store project-specific secrets in a separate private system and configure signing independently for each app. Do not treat compile-only AAB or unsigned iOS artifacts as store-ready releases.

## Obtainium Android releases (opt-in, one time per repository)
`.github/workflows/release-android.yml` publishes one signed APK to GitHub Releases for each `vMAJOR.MINOR.PATCH` tag, which [Obtainium](https://github.com/ImranR98/Obtainium) can track for updates without a store. It does nothing until the repository has all four secrets below; see [CI](CI.md#android-releases-for-obtainium) for its gates.

1. **Fix the package ID first.** Android only installs an update over an app with the same application ID and signing certificate. Decide the ID with `make setup` before the first release and never change it afterwards. This app uses `io.github.uwaang.vocabtrainer`; do not change it after the first signed release.
2. **Create and back up a private keystore** outside the repository:
   ```sh
   keytool -genkeypair -v -keystore android-release.jks -alias release -keyalg RSA -keysize 3072 -validity 10000 -storetype PKCS12
   ```
   Keep the file and both passwords in a password manager or another private store. Losing them means users must uninstall and reinstall to receive later versions.
3. **Encode it locally**: `base64 -w0 android-release.jks` (Linux), `base64 -i android-release.jks` (macOS) or `[Convert]::ToBase64String([IO.File]::ReadAllBytes("android-release.jks"))` (PowerShell). The output is the private key: never paste it into issues, PRs, chat or logs.
4. **Add repository secrets** under *Settings → Secrets and variables → Actions*: `ANDROID_RELEASE_KEYSTORE_B64`, `ANDROID_RELEASE_STORE_PASSWORD`, `ANDROID_RELEASE_KEY_ALIAS` and `ANDROID_RELEASE_KEY_PASSWORD`. Secrets are not copied into repositories created from this template, so each app signs with its own key.
5. **Tag a commit on `main`** whose Platform Builds run passed, for example `git switch main && git pull --ff-only && git tag v0.1.0 && git push origin v0.1.0`. This app starts at `v0.1.0` and moves to `v1.0.0` once the full wordbook ships; versions only go up, because Android refuses a lower versionCode. Optionally add `.github/release-notes/<tag>.md` beforehand; otherwise GitHub generates notes. Never move or reuse a published tag.
6. **Add the repository URL** (`https://github.com/<owner>/<repo>`) as a GitHub source in Obtainium and install the APK. Later tags appear as updates.

Release APKs use the same placeholder `.env` files as public CI, so Supabase Auth is in mock mode. Earlier `compile-only-android` profile APKs are signed with the public debug key and cannot be updated in place by a release; uninstall them first. Confirming an in-place update on a real device is a manual step that CI cannot prove.

## Documentation ownership
Keep this guide current when the setup tool or native build identity changes. Update `docs/CI.md` for build/QA gates and `docs/SUPABASE_FIRST.md` for authentication settings; do not reinstate historical Firebase/STRV provisioning by accident.
