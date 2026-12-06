# Product scope and status

BarNotes is a tiny, secure notes app in the macOS menu bar. The multi-note design was inspired by Antinote; only its small, simple features were copied.

## Features

- Multiple notes, one shown at a time, with a position indicator ("3 / 12") in the footer.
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

Pure logic is tested with Swift Testing at two seams, `NoteStore` (in-memory SwiftData container and key) and `MarkdownEditing` (table-driven). Glue code (`NSTextView`, `NSPanel`, hotkey, pin) has no automated tests and is checked by hand. The test host must not touch the live store, Keychain or menu bar.

Manual checklist: open with icon and hotkey; type `# Title`, Return, `- one`, Return; `⌘B`, `⌘I`, `⌘⌥2`, Tab, `⌥↑`; `[] ` then click the checkbox; `⌘N`, `⌘[`, `⌘]`; `⌘F` with arrows and Return, and Recently Deleted after `⌘D`; resize, close and reopen; `⌘P` then click another app; Settings tabs and hotkey recorder.

## Status

Main contains only the original single-note app. The rest is in open pull requests:

- #3 `multi-note-markdown`: the multi-note app above (implements issue #2). Merge first.
- #4 `caveman/fix-note-nav-shortcuts-5ed0d4`: fixes reversed `⌘[` and `⌘]`. Based on #3.
- #6 `caveman/separate-settings-screen-with-tabs-dd37af`: Settings window. Based on #3. Panel and Settings window layering with a pinned panel is unchecked.
- #5 `caveman/auto-hide-toolbars-in-note-window-807d6d`: fades the bottom toolbar after 2.5 s without mouse movement and shows it again on movement. It targets `main`, was written before the multi-note rework and will need porting. It keeps the bar visible while the old popovers are open, which #6 removes. It has no setting toggle yet.
- #1 (external): fixes Settings window layering and focus stealing.

None of #3 to #6 has been verified by hand in the running app.
