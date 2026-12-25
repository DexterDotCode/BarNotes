# Host Settings in an AppKit window

Status: proposed, pending a sandbox purchase from the Tip Jar tab

StoreKit adds its payment sheet (`NSRemoteView`) to the content view of the window it buys from. In a SwiftUI scene that view belongs to an `NSHostingController`, and AppKit warns that adding subviews to it is unsupported. That is why the Tip Jar had moved to a window of its own, which left two side windows sharing one float rule.

The Settings window is now an AppKit window owned by `SettingsWindowController`. A tab view controller in toolbar style keeps the native settings look on macOS 14. Each tab is a plain `NSView` holding the SwiftUI content, so StoreKit has a view it may add to, and the Tip Jar is a tab again (ADR-0004). The app still declares an empty `Settings` scene, because SwiftUI requires one scene; its menu item is removed.

If a sandbox purchase still logs "Adding NSRemoteView as a subview of NSHostingController.view is not supported", the Tip Jar goes back to a second window owned by the same controller, with the float rule covering both.

Update (ADR-0006): one plain `NSView` now holds the whole SwiftUI content, sidebar included, in place of a tab view controller with one view per tab. StoreKit still gets a plain view to add its sheet to, and the pending purchase check is unchanged.
