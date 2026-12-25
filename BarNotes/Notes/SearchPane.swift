import BarNotesCore
import SwiftUI

/// The list-and-search pane that replaces the editor on ⌘F.
struct SearchPane: View {
    @Bindable var model: NotesModel
    @FocusState private var fieldFocused: Bool

    var body: some View {
        VStack(spacing: 8) {
            searchField
            filterPicker
            if model.results.isEmpty {
                emptyState
            } else {
                resultsList
            }
        }
        .onAppear { fieldFocused = true }
    }

    private var searchField: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Color.mutedInk)
                .accessibilityHidden(true)
            TextField("Search notes", text: $model.query)
                .textFieldStyle(.plain)
                .focused($fieldFocused)
                .onSubmit { model.openHighlighted() }
                .onKeyPress(.downArrow) { model.moveHighlight(1); return .handled }
                .onKeyPress(.upArrow) { model.moveHighlight(-1); return .handled }
        }
        .padding(.horizontal, 9)
        .floatingBar()
    }

    private var filterPicker: some View {
        Picker("Show", selection: $model.filter) {
            Text("Notes").tag(NotesModel.Filter.notes)
            Text("Recently Deleted").tag(NotesModel.Filter.deleted)
        }
        .pickerStyle(.segmented)
        .labelsHidden()
    }

    @ViewBuilder private var emptyState: some View {
        Spacer()
        Text(model.query.isEmpty ? "No notes" : "No matches")
            .foregroundStyle(Color.mutedInk)
        Spacer()
    }

    private var resultsList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 2) {
                    ForEach(Array(model.results.enumerated()), id: \.element.id) { index, note in
                        resultButton(note, at: index)
                    }
                }
            }
            .onChange(of: model.highlighted) { _, index in
                if model.results.indices.contains(index) { proxy.scrollTo(model.results[index].id) }
            }
        }
    }

    private func resultButton(_ note: NoteContent, at index: Int) -> some View {
        let isHighlighted = index == model.highlighted
        return Button {
            model.highlighted = index
            model.openHighlighted()
        } label: {
            row(note, highlighted: isHighlighted)
        }
        .buttonStyle(.plain)
        .focusable(false)
        .accessibilityAddTraits(isHighlighted ? .isSelected : [])
        .id(note.id)
    }

    private func row(_ note: NoteContent, highlighted: Bool) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(note.title).fontWeight(.semibold).lineLimit(1)
            if !note.snippet.isEmpty {
                Text(note.snippet).font(.system(size: 12)).foregroundStyle(Color.mutedInk).lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(highlighted ? Color.primary.opacity(0.1) : .clear, in: .rect(cornerRadius: 10, style: .continuous))
        .contentShape(.rect)
    }
}
