# Glossary

**Note**: One piece of user text. Stored as Markdown source, encrypted at rest. Has created, edited and deleted dates.

**Note list order**: Newest edited first. Editing a note moves it to the front. There is no manual ordering.

**Previous / next note**: Movement through the note list by age. Previous (`⌘[`) goes to an older note and next (`⌘]`) to a newer one, like back and forward in history.

**Recently Deleted**: Filter in the search pane showing soft-deleted notes. They can be restored and are purged after 30 days.

**Blank note**: A note with no text. It is discarded when the user moves away from it.

**Panel**: The resizable window shown under the menu bar icon (`NSPanel` opened from an `NSStatusItem`). It remembers its size.

**Pin**: Keeps the panel open when it loses focus. Not restored on the next open.

**Search pane**: The `⌘F` list-and-search view that replaces the editor. It shows title (first line) and a snippet per note.

**Format bar**: The slim bar above the editor with heading, bold, italic and list buttons.

**Settings window**: A separate window with four tabs: Tip Jar, Basic Settings, Keyboard Shortcuts, Credits.

**NoteStore**: Test seam owning the note lifecycle: create, edit, soft delete, restore, purge, ordering, search, encryption and legacy migration.

**MarkdownEditing**: Test seam of pure `(text, selection) -> (text, selection)` functions for formatting, list continuation, indent and line move.
