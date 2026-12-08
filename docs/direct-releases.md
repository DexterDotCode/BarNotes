# Direct-download releases and Sparkle

BarNotes ships two ways. The `BarNotes` target is the Mac App Store build and has no updater. The `BarNotes Direct` target is the same app plus [Sparkle](https://sparkle-project.org), compiled with `DIRECT_DISTRIBUTION`. Never link Sparkle into the App Store target: App Store review rejects apps that update themselves.

The Direct build is sandboxed. Its entitlements (`BarNotes/Direct/BarNotesDirect.entitlements`) add network access and the two Mach services Sparkle's installer needs, and `Info-Direct.plist` sets `SUEnableInstallerLauncherService`.

## One-time setup

1. Generate the signing key pair. The private key goes to your Keychain.
   The tools (`generate_keys`, `generate_appcast`) sit in the resolved Sparkle package under DerivedData: `SourcePackages/artifacts/sparkle/Sparkle/bin`. Run `generate_keys` from there.
2. (Done: the key is set.) Put the printed public key in `SUPublicEDKey` in `BarNotes/Direct/Info-Direct.plist`. Until then updates are refused.
3. Check `SUFeedURL` in the same file. It points at `appcast.xml` on `main` of this repo.

## Each release

1. Raise `MARKETING_VERSION` and `CURRENT_PROJECT_VERSION` (Sparkle compares the build number, so it must always grow).
2. Archive `BarNotes Direct`, sign with Developer ID, notarize and staple (see the `asc-notarization` skill), then zip `BarNotes.app` with `ditto -c -k --keepParent`.
3. Put the zip in an empty folder with earlier release zips and run `generate_appcast <folder> --download-url-prefix https://github.com/DexterDotCode/BarNotes/releases/download/<tag>/`. It signs each entry and writes `appcast.xml`.
4. Create the GitHub release with the zip attached, then commit the new `appcast.xml` to `main`.
