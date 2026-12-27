# Releasing

1. In `CHANGELOG.md`, rename "Unreleased" to the new version, and set the same version in `pubspec.yaml`.
2. Push a version tag, as below.
3. Once the release is published, set the new version in the website's `public/version.json` and deploy it. Installed apps read that file for "Check for updates".

Package name: `in.alien501.lrcgen` (Android does not allow `-` in package names).

`.github/workflows/release.yml` builds signed APKs and publishes them as a GitHub release when a version tag is pushed:

```
git tag v1.0.0
git push origin v1.0.0
```

It can also be started by hand from the Actions tab with a version number. Each release has a universal APK and smaller per-ABI ones (`arm64-v8a` fits most phones), plus `SHA256SUMS.txt`.

Add these repository secrets first (Settings → Secrets and variables → Actions):

| Secret | Value |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | the keystore, base64 encoded: `base64 -i upload-keystore.jks \| pbcopy` |
| `ANDROID_KEYSTORE_PASSWORD` | the keystore password |
| `ANDROID_KEY_ALIAS` | the key alias |
| `ANDROID_KEY_PASSWORD` | the key password |

To sign release builds on your own machine, create `android/key.properties` (git ignores it):

```
storeFile=/absolute/path/to/upload-keystore.jks
storePassword=...
keyAlias=...
keyPassword=...
```

Without it, `flutter build apk --release` still works but is signed with the debug key. Keep the same keystore for every release: Android only installs an update signed with the key the app was first installed with.

`.github/workflows/ci.yml` runs the analyzer and tests on every push and pull request.
