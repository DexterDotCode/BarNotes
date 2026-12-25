# Keep notes as Markdown source, styled live

Status: accepted

The body is plain Markdown text and the editor (an `NSTextView` wrapped for SwiftUI) styles it live with dimmed markers. The alternative was true rich text (RTF or archived attributed strings). Markdown makes search, copy-as-Markdown, encryption and plain-text paste trivial and needs far less code.

The cost is that markers such as `**` stay visible, though dimmed. Supported: H1-H3, bold, italic, bullet, numbered and task lists. Not supported: underline (Markdown has none), code and code blocks. SwiftUI's rich `TextEditor` needs macOS 26, so it is not used. Task checkboxes are clickable.

Update (ADR-0006): two markers are no longer just dimmed. A task's `- [ ] ` is clear and the editor draws a checkbox over it, and a heading's `#` hangs in the margin and shows only while the bars do. The text itself is unchanged, so copy, search and storage still see plain Markdown.
