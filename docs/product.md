# Product scope and status

BarNotes is a tiny, secure notes app in the macOS menu bar. The multi-note design was inspired by Antinote; only its small, simple features were copied.

## Features

- Multiple notes, one shown at a time, with a position indicator ("3 / 12", oldest note is 1) in the footer.
- Markdown formatting with live styling (see ADR 0002), drawn task checkboxes, a format bar whose Aa button is a menu (Heading 1 to 3 and Body), word count, and copy (Markdown by default, "Copy as plain text" in the menu).
- Encrypted local storage (ADR 0001), soft delete with Recently Deleted, auto-discard of blank notes.
- Resizable, pinnable panel and a global hotkey (ADR 0003).
- Settings window with a sidebar (ADR 0004, ADR 0006), including a read-only shortcut cheat-sheet.
- Eight note colours plus Translucent, four note fonts, a menu bar icon picker and a tip jar.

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
| `⌘↩` | Open link under cursor |
| `Tab` / `⇧Tab` | Indent / outdent list item |

Typing `# `, `- `, `* `, `1. ` or `[] ` auto-formats. Return continues a list and Return on an empty item leaves it. Numbered items renumber.

## Out of scope

Underline, code and code blocks, math and keywords, extensions, iCloud sync, OCR, timer, card view, multi-select, find-and-replace, translucency, pin or favorite notes, manual reorder, last-edited timestamps, Liquid Glass (macOS 26 only; make it its own issue if wanted).

## Antinote reference

Antinote (antinote.io) is a one-time-purchase macOS notes app. Adopted: pin, global hotkey, `⌘[`/`⌘]` navigation, `⌘F` list and search, recoverable trash, line move, text size, `⌘↩` for links, auto lists. Skipped: slotted notes, JavaScript extensions, math engine, iCloud sync, Screenshot to Text, timer, URL schemes, export integrations, card view. Its default global hotkey `⌥A` types "å" in many apps, so BarNotes uses `⌥⌘B`.

## Testing

Pure logic is tested with Swift Testing at these seams:

- `NoteStore`, with an in-memory SwiftData container and key.
- `MarkdownEditing`, table-driven.
- `NotesModel`, over an in-memory `NoteStore` and its own `UserDefaults` suite.
- `SearchPaneModel`, over an in-memory `NoteStore`: query, filter, results and highlight.
- `Preferences`, over its own `UserDefaults` suite: defaults, ranges, stored keys and values from earlier versions.
- `Command`: matching by character, scopes and the Settings shortcut list.
- `PanelPlacement`: default and minimum sizes and keeping the Panel on screen.
- `PanelSession`: open, close, pin, focus loss, discarding the Search pane on close, saving on deactivation and quit, routing Esc and Panel commands, the icon click debounce and raising Settings over a pinned Panel.
- `PanelInputAdapter`: turning key events into Panel session input (Esc, Esc with modifiers, Esc while an input method is composing, Panel commands), and lost key status into focus loss once the change has settled.
- `BarsVisibility`, on a fake clock: when the Bars show, what holds them and when they fade.
- `TipsStore`, over a fake shop: purchase and load states.
- `MarkdownStyler`: checkbox and heading marker attributes.
- `NoteTypography`: the font of each block.
- `TaskCheckbox`, over an offscreen layout manager: where the box is drawn and which clicks hit it.
- `MarkdownEditor.Coordinator`, on a bare text view: loading, restyling, recolouring and focus.
- `BarMenu`: the text style menu's checkmark and choices.
- Hosting roots, app-hosted in an offscreen window: the editor's undo across notes, releasing the Search pane when the Panel closes, every window's content building with the shared environment, and the Bars showing on each open and taking keyboard focus while hidden.
- `AppComposition`, the one place that builds the app's object graph. The app delegate and the app-hosted tests both use it; tests give it an in-memory store, their own `UserDefaults` suite and stand-ins for the Panel window (`TestApp`).

`NoteStore`, `MarkdownEditing`, the Markdown line parser and note content live in the local `BarNotesCore` package. Their tests run with no app host, through `swift test` in `BarNotesCore/` or the `BarNotes` scheme's test action, which also runs the app-hosted tests.

AppKit glue (`NSTextView`, `NSPanel`, the hotkey, window levels) is checked by hand. The test host must not touch the live store, Keychain or menu bar.

Manual checklist: open with icon and hotkey; type `# Title`, Return, `- one`, Return; `⌘B`, `⌘I`, `⌘⌥2`, Tab, `⌥↑`; `[] ` then click the checkbox; `⌘N`, `⌘[`, `⌘]`; `⌘F` with arrows and Return, and Recently Deleted after `⌘D`; resize, close and reopen; `⌘P` then click another app; scroll a long note under the bars; both bar menus, by mouse and keyboard; Settings tabs and hotkey recorder; everything in light and dark.

## Status

The multi-note app, the `⌘[`/`⌘]` direction fix, the Settings window and toolbar auto-hide are on `main`. Recent work on `main` (spec #38, merged 2026-12-23):

- A failed save keeps the edit, shows "Not saved" and retries on the next save. The open note's text is the truth, and a save patches one note instead of reloading all of them.
- Settings is hosted in an AppKit window (`SettingsWindowController`), and the Tip Jar is a tab in it again. The Tip Jar's state machine is tested behind a shop port (`TipShop`).
- `PanelSession` routes Panel commands and Esc, so close and pin work even when notes fail to open.
- Every hosting root gets the same app environment (`AppEnvironment`).

[ADR 0005](adr/0005-host-settings-in-an-appkit-window.md) stays proposed until a sandbox purchase confirms that StoreKit's payment sheet attaches to the Tip Jar tab without AppKit warnings.

Nothing here has been verified by hand in the running app, and the Swift test suite has not been run from this status update.

The redesign (ADR 0006) was written without a Mac: it has been syntax-checked only, not built, tested or seen running.

The Bars show each time the Panel opens and fade out after 2.5 seconds without typing, mouse movement or a move to another note; any of these brings them back. They stay visible while the pointer rests on a Bar, keyboard focus is inside one, VoiceOver is on, or the search pane or one of their menus is open. When the last of these ends, the 2.5 seconds start again. The footer also stays while a note is not saved. A hidden Bar ignores clicks, but keyboard focus can move into it, which reveals the Bars. There is no setting to turn auto-hide off.

A pinned Panel floats above normal windows. When Settings becomes key over it, Settings floats too, and it returns to the normal level once the Panel is unpinned or closed.
