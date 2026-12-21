# Release builds and archives

Use the checked-in [Release command](../scripts/release-ios.py) from the repository root on a Mac with Xcode. It builds the app and embedded Share extension in Release, checks their effective configuration and produced bundles, and retains evidence under ignored `.build/releases/`. It does not install on a device, export an IPA, or upload a release.

For distribution signing, Xcode Organizer upload, beta review metadata, and private invitations, follow [Private TestFlight release](TestFlight.md).

The checker also verifies that both produced bundles contain their audited `PrivacyInfo.xcprivacy`, both declare the Boolean `ITSAppUsesNonExemptEncryption = NO`, and the app includes a nonempty `PRIVACY.md` identical to its source. These checks catch packaging drift; they do not certify privacy answers or export eligibility.

## Check a Release build

```sh
python3 scripts/release-ios.py check
```

This unsigned generic iOS Simulator build needs no signing account and does not boot a simulator. It checks matching bundle versions, expected identifiers, shared Keychain configuration, each target’s effective entitlements path and declaration, extension embedding, and Release compiler settings. It rejects Debug compilation, testability, test bundles, and compiled UI-test control markers in either executable. A missing, redirected, unresolved or malformed entitlements file fails the check before compilation. Both files must declare the single shared Keychain group and omit App Groups. The temporary UI-test store and reduced-motion override are available only in Debug builds.

The **Release Verify** CI check runs this command for source changes, main pushes, and manual runs. Documentation-only pull requests pass the required check after Ubuntu repository verification, without starting a macOS runner. CI keeps the compact report and notes for 14 days; the full build log is uploaded on failure or when a manual run requests `full_evidence`, for seven days. The report also records elapsed settings, build, and cleanup times and log size. Host tests cover malformed settings, bundle mismatches, signing mismatches, command failures, and command boundaries. A separate compiler regression checks actual inbox behavior in both Debug and Release when `swiftc` is available.

## Create a versioned archive

For a local build without signing:

```sh
python3 scripts/release-ios.py archive --version 1.0.0 --build-number 2 --unsigned
```

For a signed archive, use the same local team for both targets:

```sh
python3 scripts/release-ios.py archive --version 1.0.0 --build-number 2 --team YOUR_TEAM_ID
```

The project does not commit a team. A signed invocation must have a team supplied with `--team` or already configured locally, plus a usable signing identity and profiles. The command uses existing local provisioning; it does not enable automatic profile updates. Follow [Development](Development.md#install-on-iphone-or-ipad) for signing setup.

The archive uses generic iOS, Release configuration, and a fresh output directory. Version and build inputs apply to both targets for this invocation without rewriting project settings. The extension retains `SKIP_INSTALL=YES` so it is embedded in the app rather than archived separately. The command requires three numeric components for `--version` and a positive integer for `--build-number`; increment the build for each release candidate. Apple describes these fields in [CFBundleShortVersionString](https://developer.apple.com/documentation/bundleresources/information-property-list/cfbundleshortversionstring) and [CFBundleVersion](https://developer.apple.com/documentation/bundleresources/information-property-list/cfbundleversion).

Pass `--notes-file /path/to/release-notes.md` to include your short user-facing change notes. Without that option, the command writes build metadata and validation notes. `--timeout-seconds` bounds Xcode execution; `--help` lists supported options.

## Read the result

Each invocation prints its retained report path. Its fresh directory contains `report.json`, `xcodebuild.log`, and `release-notes.md`; successful archive invocations also retain `Yarms-<version>-<build>.xcarchive`. The report records source commit and working-tree state, requested mode, versions, paths, validation outcome, signing status, and failure details. Run from a clean saved commit when preparing a candidate that others need to reproduce. Reports and archives stay local and ignored by Git. The `check` command removes its temporary app build products after inspection and marks them as not retained in the report; archive bundles are retained.

A failed Xcode command or failed artifact check returns a nonzero exit status and preserves evidence. An interrupt or timeout stops the command's owned process group. Cleanup removes only that invocation's temporary DerivedData, while retaining reports, logs, and archives.

If removing DerivedData also fails, the report and release notes retain the original build, artifact or signing failure alongside the cleanup diagnostic. A cleanup-only failure still fails validation and records that build data was retained.

The CLI defers SIGINT/SIGTERM through owned cleanup and the initial terminal report/notes writes. A signal received during that phase produces retained failed evidence and a nonzero exit without erasing an earlier diagnostic. The prior signal handlers are restored after finalization. Five focused cleanup/error/signal regressions passed in the final 47-test host suite.

An unsigned success verifies Release compilation and packaging; signing is explicitly unchecked. A signed success additionally verifies both code signatures, actual team identifiers, application identifiers, and the resolved shared Keychain entitlement. It does not certify profile expiry, distribution eligibility, App Store acceptance, or cross-process Keychain behavior on a phone. Keep the [signed-device checks](Testing.md#signed-iphone-checks) and final distribution review before releasing through TestFlight or the App Store.

## Local validation record

On October 9, 2026, Xcode 27 passed the unsigned Release simulator check and both signed and unsigned iOS archives for version 1.0.0, build 2. The archives came from clean commit `d680d02`; both retained their bundles, logs, reports, and notes while removing temporary DerivedData. The signed archive verified matching app/extension teams and their actual default shared Keychain group. Repository verification passed all 40 host tests, and a fresh iOS 27 simulator passed eight focused Foundation and reduced-motion Paste checks with successful cleanup. The Apple-platform review found no remaining blocking issue. These are build and regression results within the limits described above.

On October 12, review identified that the unsigned gate checked the shared Keychain build setting without verifying the effective entitlements file. The checker now validates each target's resolved path and declaration before building, with regressions for absent, redirected, unresolved, malformed and mismatched entitlements. All 42 host tests and a real unsigned Release check passed, including after the gentle completion-loop change. The latest unsigned check does not establish signed archive or distribution readiness for that new UI revision.
