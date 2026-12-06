# Replace MenuBarExtra with a status item and panel

Status: accepted

`MenuBarExtra(.window)` cannot resize, pin or keep a remembered size. The app uses an `NSStatusItem` plus a borderless `NSPanel` instead. The panel opens under the icon, resizes (minimum 320x240) and remembers its size. It closes on focus loss, `Esc` or `⌘W` unless pinned, and opens on the active Space with no Dock icon.

A borderless panel cannot take keyboard input by default, so it overrides `canBecomeKey` and the text view becomes first responder on open. The global hotkey uses the `KeyboardShortcuts` package (the only third-party dependency besides KeychainAccess), default `⌥⌘B`, with a recorder in Settings. A hard-coded Carbon hotkey was rejected because it cannot be changed.
