# Redesign around floating bars and a Settings sidebar

Status: accepted, pending a check by hand in the running app

The design is the "Native macOS (Apple HIG)" page of the BarNotes design canvas. The note is the content, and controls float over it.

- **Note bars.** The format bar, pin and footer float over the note in translucent capsules. Text scrolls under them, using the scroll view's content insets. They show on typing and on mouse movement, and fade after 2.5 idle seconds. Update: they also show each time the Panel opens and on a move to another note, and stay while the pointer or keyboard focus is on one or VoiceOver is on.
- **Bar menus are `NSMenu`s.** SwiftUI's `Menu` cannot show an item in its own font, and a popover takes key status, which would close the Panel. An `NSMenu` avoids both. The canvas also puts a text size stepper in the text style menu; it was left out, so the size is set in Settings or with `⌘+` and `⌘-`.
- **The editor uses TextKit 1.** `MarkdownTextView` draws task checkboxes at positions its `NSLayoutManager` reports. `MarkdownEditor` asks for TextKit 1 explicitly, because touching `layoutManager` on a TextKit 2 view switches it silently.
- **Settings has a sidebar.** SwiftUI draws it, and the selected tab lives in `Preferences`. The Tip Jar stays a tab, although the canvas shows a window of its own, so that Settings remains the only other window.
- **The GitHub build has no Tip Jar tab.** App Store purchases don't work there. The heart button opens About, which links to Buy Me a Coffee.

Materials are the standard ones, because the app supports macOS 14 and Liquid Glass needs macOS 26.

Stored settings from earlier versions still load. Indigo became Lilac, Translucent stays, and a menu bar icon that is no longer offered stays selectable while it is in use.
