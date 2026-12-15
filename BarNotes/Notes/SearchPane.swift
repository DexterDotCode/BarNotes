import SwiftUI

/// The list-and-search pane that replaces the editor on ⌘F.
struct SearchPane: View {
    @Bindable var model: NotesModel
    @FocusState private var fieldFocused: Bool

    var body: some View {
        VStack(spacing: 8) {
            TextField("Search notes", text: $model.query)
                .textFieldStyle(.roundedBorder)
                .focused($fieldFocused)
                .onSubmit { model.openHighlighted() }
                .onKeyPress(.downArrow) { model.moveHighlight(1); return .handled }
                .onKeyPress(.upArrow) { model.moveHighlight(-1); return .handled }

            Picker("Show", selection: $model.filter) {
                Text("Notes").tag(NotesModel.Filter.notes)
                Text("Recently Deleted").tag(NotesModel.Filter.deleted)
            }
            .pickerStyle(.segmented)
            .labelsHidden()

            if model.results.isEmpty {
                Spacer()
                Text(model.query.isEmpty ? "No notes" : "No matches")
                    .foregroundStyle(.secondary)
                Spacer()
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 2) {
                            ForEach(Array(model.results.enumerated()), id: \.element.id) { index, note in
                                Button {
                                    model.highlighted = index
                                    model.openHighlighted()
                                } label: {
                                    row(note, highlighted: index == model.highlighted)
                                }
                                .buttonStyle(.plain)
                                .focusable(false)
                                .accessibilityAddTraits(index == model.highlighted ? .isSelected : [])
                                .id(note.id)
                            }
                        }
                    }
                    .onChange(of: model.highlighted) { _, index in
                        if model.results.indices.contains(index) { proxy.scrollTo(model.results[index].id) }
                    }
                }
            }
        }
        .onAppear { fieldFocused = true }
    }

    private func row(_ note: NoteContent, highlighted: Bool) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(note.title).fontWeight(.medium).lineLimit(1)
            if !note.snippet.isEmpty {
                Text(note.snippet).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(highlighted ? Color.accentColor.opacity(0.2) : .clear, in: .rect(cornerRadius: 6))
        .contentShape(.rect)
    }
}
