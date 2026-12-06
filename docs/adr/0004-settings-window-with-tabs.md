# Use a Settings window instead of popovers

Status: accepted

Popovers opened from the footer buttons did not position accurately. One SwiftUI `Settings` scene now holds four tabs: Tip Jar, Basic Settings, Keyboard Shortcuts and Credits. The heart button opens the Tip Jar tab and the ellipsis opens Basic Settings. The last tab used is remembered. Launch-at-login handling lives in Basic Settings, Quit, GitHub and Leave a Review in Credits, and the hotkey recorder plus the read-only shortcut list in Keyboard Shortcuts.

The panel hides on focus loss as usual, including when the Settings window takes focus, so it never covers the window.
