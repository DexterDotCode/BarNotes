# Glossary

**Note**: One piece of user text. Stored as Markdown source, encrypted at rest. Has created, edited and deleted dates.

**Save cycle**: How edits to the open note reach the store. The text in the editor is the truth for the open note; the footer word count reads it. An edit is saved one second after typing stops, and at once on close, focus loss and before moving to another note. A failed save keeps the edit, shows "Not saved" in the footer and is retried on the next save; until it succeeds, the user cannot move to another note.

**Note list order**: Newest edited first, in the search pane only. Editing a note moves it to the front there. There is no manual ordering.

**Note number**: A note's place in creation order, oldest = 1, shown as "3 / 12" in the footer. Editing or adding newer notes never changes it. Deleting a note renumbers the ones after it.

**Previous / next note**: Movement by note number. Previous (`⌘[`) goes to an older note and next (`⌘]`) to a newer one, like back and forward in history.

**Recently Deleted**: Filter in the search pane showing soft-deleted notes. They can be restored and are purged after 30 days.

**Blank note**: A note with no visible text (empty or only whitespace). It is discarded, never kept in Recently Deleted: when the user moves away from it, and when the user deletes it.

**Panel**: The resizable window shown under the menu bar icon (`NSPanel` opened from an `NSStatusItem`). It remembers its size.

**Pin**: Keeps the panel open when it loses focus. Not restored on the next open.

**Panel session**: The open, close and pin policy for the Panel. Opening starts unpinned, out of search, with the cursor in the note. Closing saves pending edits and discards the Search pane. Losing focus closes the Panel unless it is pinned, and a click on the menu bar icon right after that close is ignored. While pinned, other windows such as Settings float in front of it. It also routes Panel commands and Esc: Esc leaves search, else closes the Panel, and is left to the input method while composing. Close and pin work even when notes failed to open. It saves pending edits on close, focus loss, app deactivation and quit.

**Search pane**: The `⌘F` list-and-search view that replaces the editor. It shows title (first line) and a snippet per note. Its query, filter, results, highlight and decrypted notes exist only while it is open: leaving search or closing the Panel discards them.

**Command**: A user-invokable action with its shortcut, label and scope (Panel or editor). Shortcuts match the character a key types, so they follow the keyboard layout.

**Format bar**: The capsule floating above the note with text style, bold, italic and list buttons. The text style button opens a menu with the headings and body.

**Bars**: The format bar, the pin button and the footer. They float over the note. They show each time the Panel opens and on typing, mouse movement or a move to another note, and fade when idle. They stay while the pointer or keyboard focus is on a Bar, while VoiceOver is on, and while the search pane or a bar menu is open.

**Note colour**: The paper colour of the Panel, one for all notes: Paper, Butter, Mint, Lilac, Peach, Sky, Rose, Lime or Translucent.

**Settings window**: A separate window with a sidebar of four tabs: Basic, Shortcuts, Tip jar, About. The GitHub build has no Tip jar tab. It is the only window besides the Panel. The heart button opens it on the Tip jar tab (About in the GitHub build) and the ellipsis on Basic. Over a pinned Panel it floats.

**Tip Jar**: Settings tab where the user buys a consumable tip. A purchase ends thanked, cancelled, pending or failed; only thanked and failed show an alert. If the tips fail to load, the tab says so and offers Try Again.

**Preferences**: The owner of the settings the user chooses, their defaults and ranges. Font size, for example, defaults to 15 points and stays within 9 to 32. App state the user never picks, such as the last viewed note, is not a preference and stays with its owner.

**NoteStore**: Test seam owning the note lifecycle: create, edit, soft delete, restore, purge, ordering, search, encryption and legacy migration.

**MarkdownEditing**: Test seam of pure `(text, selection) -> (text, selection)` functions for formatting, list continuation, indent and line move. It also reports the block style of the selected lines, and can set a block style or toggle it.

**Block style**: What a line is: body, heading 1 to 3, or a bulleted, numbered or task list item. A blank line is body. A selection has one block style, or is mixed when its lines differ. The text style menu checks that style, checks nothing when mixed, and sets the chosen style on every selected line. A shortcut or list button toggles: it returns the lines to body only when every one already has the style.
