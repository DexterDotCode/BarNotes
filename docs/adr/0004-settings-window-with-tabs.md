# Use a Settings window instead of popovers

Status: accepted

Popovers opened from the footer buttons did not position accurately. One SwiftUI `Settings` scene now holds four tabs: Tip Jar, Basic Settings, Keyboard Shortcuts and Credits. The heart button opens the Tip Jar tab and the ellipsis opens Basic Settings. The last tab used is remembered. Launch-at-login handling lives in Basic Settings, Quit, GitHub and Leave a Review in Credits, and the hotkey recorder plus the read-only shortcut list in Keyboard Shortcuts.

The panel hides on focus loss as usual, including when the Settings window takes focus, so it never covers the window.

Note (spec #13): a pinned Panel does not hide on focus loss and floats above normal windows. When Settings becomes key over a pinned Panel, `PanelSession` raises Settings to float as well, and returns it to the normal level once the Panel is unpinned or closed.

The window is hosted in AppKit rather than in a SwiftUI `Settings` scene; see ADR-0005 (proposed).

Update (ADR-0006): the tabs are now a sidebar, in the order Basic, Shortcuts, Tip jar, About (formerly Credits).
