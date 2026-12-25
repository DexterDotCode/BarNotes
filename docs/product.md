# Product scope and status

BarNotes is a tiny, secure notes app in the macOS menu bar. The multi-note design was inspired by Antinote; only its small, simple features were copied.

## Features

- Multiple notes, one shown at a time, with a position indicator ("3 / 12", oldest note is 1) in the footer.
- Markdown formatting with live styling (see ADR 0002), a format bar whose H button is a menu (H1, H2, H3, Body), word count, and copy (Markdown by default, "Copy as plain text" in the menu).
- Encrypted local storage (ADR 0001), soft delete with Recently Deleted, auto-discard of blank notes.
- Resizable, pinnable panel and a global hotkey (ADR 0003).
- Tabbed Settings window (ADR 0004), including a read-only shortcut cheat-sheet.
- The existing icon picker, themes, fonts and tip jar still work.

## Shortcuts

| Keys | Action |
| --- | --- |
| `⌥⌘B` | Toggle panel (global, configurable) |
| `⌘N` | New note |
| `⌘[` / `⌘]` | Previous (older) / next (newer) note |
| `⌘F` | Search pane |
| `⌘D` | Delete note (soft) |
| `⌘P` | Pin panel |
| `⌘W`, `Esc` | Close panel |
| `⌘B`, `⌘I` | Bold, italic |
| `⌘⌥1/2/3/0` | Heading 1/2/3, body |
| `⌘⇧8` / `⌘⇧7` / `⌘⇧9` | Bullet, numbered, task list |
| `⌥↑` / `⌥↓` | Move line |
| `⌘+` / `⌘-` | Text size |
| `⌘Return` | Open link under cursor |
| `Tab` / `⇧Tab` | Indent / outdent list item |

Typing `# `, `- `, `* `, `1. ` or `[] ` auto-formats. Return continues a list and Return on an empty item leaves it. Numbered items renumber.

## Out of scope

Underline, code and code blocks, math and keywords, extensions, iCloud sync, OCR, timer, card view, multi-select, find-and-replace, translucency, pin or favorite notes, manual reorder, last-edited timestamps, Liquid Glass (macOS 26 only; make it its own issue if wanted).

## Antinote reference

Antinote (antinote.io) is a one-time-purchase macOS notes app. Adopted: pin, global hotkey, `⌘[`/`⌘]` navigation, `⌘F` list and search, recoverable trash, line move, text size, `⌘Return` for links, auto lists. Skipped: slotted notes, JavaScript extensions, math engine, iCloud sync, Screenshot to Text, timer, URL schemes, export integrations, card view. Its default global hotkey `⌥A` types "å" in many apps, so BarNotes uses `⌥⌘B`.

## Testing

Pure logic is tested with Swift Testing at these seams:

- `NoteStore`, with an in-memory SwiftData container and key.
- `MarkdownEditing`, table-driven.
- `NotesModel`, over an in-memory `NoteStore` and its own `UserDefaults` suite.
- `Preferences`, over its own `UserDefaults` suite: defaults, ranges and stored keys.
- `Command`: matching by character, scopes and the Settings shortcut list.
- `PanelPlacement`: default and minimum sizes and keeping the Panel on screen.
- `PanelSession`: open, close, pin, focus loss, saving on deactivation and quit, routing Esc and Panel commands, the icon click debounce and raising Settings over a pinned Panel.
- `TipsStore`, over a fake shop: purchase and load states.
- Hosting roots, app-hosted in an offscreen window: the editor's undo across notes, and every window's content building with the shared environment.

`NoteStore`, `MarkdownEditing`, the Markdown line parser and note content live in the local `BarNotesCore` package. Their tests run with no app host, through `swift test` in `BarNotesCore/` or the `BarNotes` scheme's test action, which also runs the app-hosted tests.

AppKit glue (`NSTextView`, `NSPanel`, the hotkey, window levels) is checked by hand. The test host must not touch the live store, Keychain or menu bar.

Manual checklist: open with icon and hotkey; type `# Title`, Return, `- one`, Return; `⌘B`, `⌘I`, `⌘⌥2`, Tab, `⌥↑`; `[] ` then click the checkbox; `⌘N`, `⌘[`, `⌘]`; `⌘F` with arrows and Return, and Recently Deleted after `⌘D`; resize, close and reopen; `⌘P` then click another app; Settings tabs and hotkey recorder.

## Status

The multi-note app, the `⌘[`/`⌘]` direction fix, the Settings window and toolbar auto-hide are on `main`. Recent work on `main` (spec #38, merged 2026-12-23):

- A failed save keeps the edit, shows "Not saved" and retries on the next save. The open note's text is the truth, and a save patches one note instead of reloading all of them.
- Settings is hosted in an AppKit window (`SettingsWindowController`), and the Tip Jar is a tab in it again. The Tip Jar's state machine is tested behind a shop port (`TipShop`).
- `PanelSession` routes Panel commands and Esc, so close and pin work even when notes fail to open.
- Every hosting root gets the same app environment (`AppEnvironment`).

[ADR 0005](adr/0005-host-settings-in-an-appkit-window.md) stays proposed until a sandbox purchase confirms that StoreKit's payment sheet attaches to the Tip Jar tab without AppKit warnings.

Nothing here has been verified by hand in the running app, and the Swift test suite has not been run from this status update.

The format bar and footer fade out after 2.5 seconds without mouse movement and return on movement. They stay visible while the search pane is open, and a hidden bar ignores clicks. Menus opened from the footer do not keep it visible, and there is no setting to turn auto-hide off.

A pinned Panel floats above normal windows. When Settings becomes key over it, Settings floats too, and it returns to the normal level once the Panel is unpinned or closed.
