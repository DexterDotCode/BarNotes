import { parseLine, renderNote, type Block } from '../lib/markdown';

type Selection2 = [start: number, end: number];
interface Snapshot {
  text: string;
  selection: Selection2;
}

const markers: Record<Block, (index: number) => string> = {
  h1: () => '# ',
  h2: () => '## ',
  h3: () => '### ',
  body: () => '',
  bullet: () => '- ',
  number: (index) => `${index + 1}. `,
  task: () => '- [ ] ',
};

/**
 * A small live Markdown editor. The text is the truth: every edit changes the text, then
 * the lines are drawn again and the caret is put back at its text offset.
 */
export class NoteEditor {
  text: string;
  private undoStack: Snapshot[] = [];
  private redoStack: Snapshot[] = [];
  private lastEdit = 0;
  private lastSelection: Selection2;

  constructor(
    private root: HTMLElement,
    text: string,
    private onChange: () => void,
  ) {
    this.text = text;
    this.lastSelection = [text.length, text.length];
    root.addEventListener('beforeinput', (event) => this.beforeInput(event));
    root.addEventListener('input', () => {
      if (!this.composing) this.readBack();
    });
    root.addEventListener('compositionstart', () => {
      this.composing = true;
    });
    root.addEventListener('compositionend', () => {
      this.composing = false;
      this.readBack();
    });
    root.addEventListener('keydown', (event) => this.keyDown(event));
    root.addEventListener('click', (event) => this.click(event));
    document.addEventListener('selectionchange', () => {
      const selection = this.readSelection();
      if (selection) this.lastSelection = selection;
    });
  }

  private composing = false;

  load(text: string) {
    this.text = text;
    this.undoStack = [];
    this.redoStack = [];
    this.lastSelection = [text.length, text.length];
    this.root.innerHTML = renderNote(text);
    this.onChange();
  }

  focus() {
    this.root.focus({ preventScroll: true });
    this.placeSelection(this.lastSelection);
  }

  format(kind: Block | 'bold' | 'italic') {
    if (kind === 'bold') this.toggleWrap('**');
    else if (kind === 'italic') this.toggleWrap('*');
    else this.setBlock(kind);
    this.focus();
  }

  // Editing

  private commit(text: string, selection: Selection2, joinsLastEdit = false) {
    const now = Date.now();
    if (!joinsLastEdit || now - this.lastEdit > 600) {
      this.undoStack.push({ text: this.text, selection: this.lastSelection });
      this.redoStack = [];
    }
    this.lastEdit = joinsLastEdit ? now : 0;
    this.show(text, selection);
  }

  private show(text: string, selection: Selection2) {
    this.text = text;
    this.lastSelection = selection;
    this.root.innerHTML = renderNote(text);
    if (document.activeElement === this.root) this.placeSelection(selection);
    this.onChange();
  }

  private step(from: Snapshot[], to: Snapshot[]) {
    const snapshot = from.pop();
    if (!snapshot) return;
    to.push({ text: this.text, selection: this.lastSelection });
    this.lastEdit = 0;
    this.show(snapshot.text, snapshot.selection);
  }

  private replace(insert: string) {
    const [start, end] = this.selection;
    const caret = start + insert.length;
    this.commit(this.text.slice(0, start) + insert + this.text.slice(end), [caret, caret]);
  }

  private beforeInput(event: InputEvent) {
    const type = event.inputType;
    if (this.composing || type === 'insertCompositionText') return;
    const [start, end] = this.selection;
    if (type === 'insertParagraph' || type === 'insertLineBreak') {
      event.preventDefault();
      this.newLine();
    } else if (type === 'historyUndo' || type === 'historyRedo') {
      event.preventDefault();
      if (type === 'historyUndo') this.step(this.undoStack, this.redoStack);
      else this.step(this.redoStack, this.undoStack);
    } else if (type === 'insertFromPaste' || type === 'insertFromDrop') {
      event.preventDefault();
      const pasted = event.dataTransfer?.getData('text/plain') ?? event.data ?? '';
      this.replace(pasted.replace(/\r\n?/g, '\n'));
    } else if (type.startsWith('format')) {
      event.preventDefault();
    } else if (start !== end && (type === 'insertText' || type.startsWith('delete'))) {
      // Across lines the browser would merge elements, so edit the text instead.
      event.preventDefault();
      this.replace(type === 'insertText' ? (event.data ?? '') : '');
    }
  }

  /** Takes over what the browser typed or deleted, and applies the list shorthands. */
  private readBack() {
    let text = this.lineNodes
      .map((node) => node.textContent ?? '')
      .join('\n')
      .replace(/\u00a0/g, ' ');
    let [start] = this.selection;
    const lineStart = text.lastIndexOf('\n', start - 1) + 1;
    const typed = text.slice(lineStart, start);
    const shorthand = { '[] ': '- [ ] ', '* ': '- ' }[typed];
    if (shorthand && text.length > this.text.length) {
      text = text.slice(0, lineStart) + shorthand + text.slice(start);
      start = lineStart + shorthand.length;
    }
    this.commit(text, [start, start], true);
  }

  private newLine() {
    const [start] = this.selection;
    const lineStart = this.text.lastIndexOf('\n', start - 1) + 1;
    const lineEnd = (this.text + '\n').indexOf('\n', start);
    const line = parseLine(this.text.slice(lineStart, lineEnd));
    const isList = line.block === 'bullet' || line.block === 'number' || line.block === 'task';
    const contentStart = lineStart + line.indent.length + line.marker.length;
    if (isList && line.content.trim() === '') {
      this.commit(this.text.slice(0, lineStart) + this.text.slice(lineEnd), [lineStart, lineStart]);
    } else if (isList && start >= contentStart) {
      const next =
        line.block === 'number' ? `${parseInt(line.marker) + 1}. ` : markers[line.block](0);
      this.replace(`\n${line.indent}${next}`);
    } else {
      this.replace('\n');
    }
  }

  private setBlock(block: Block) {
    const [start, end] = this.lastSelection;
    const from = this.text.lastIndexOf('\n', start - 1) + 1;
    const to = (this.text + '\n').indexOf('\n', end);
    const lines = this.text.slice(from, to).split('\n').map(parseLine);
    const target = lines.every((line) => line.block === block) ? 'body' : block;
    const changed = lines
      .map((line, index) => line.indent + markers[target](index) + line.content)
      .join('\n');
    const caret = Math.max(from, end + changed.length - (to - from));
    this.commit(this.text.slice(0, from) + changed + this.text.slice(to), [caret, caret]);
  }

  private toggleWrap(marker: string) {
    let [start, end] = this.lastSelection;
    if (start === end) {
      // With no selection, use the word around the caret.
      while (start > 0 && /[^\s*]/.test(this.text[start - 1])) start--;
      while (end < this.text.length && /[^\s*]/.test(this.text[end])) end++;
    }
    const inner = this.text.slice(start, end);
    if (inner.includes('\n')) return;
    const size = marker.length;
    const before = this.text.slice(0, start);
    const after = this.text.slice(end);
    const stars = /\**$/.exec(before)![0].length;
    const isWrapped = size === 2 ? stars >= 2 : stars % 2 === 1;
    if (isWrapped && after.startsWith(marker)) {
      this.commit(before.slice(0, -size) + inner + after.slice(size), [start - size, end - size]);
    } else {
      this.commit(before + marker + inner + marker + after, [start + size, end + size]);
    }
  }

  private keyDown(event: KeyboardEvent) {
    if (!(event.metaKey || event.ctrlKey)) return;
    const run = (action: () => void) => {
      event.preventDefault();
      action();
    };
    const key = event.key.toLowerCase();
    if (event.altKey) {
      const block = ({ Digit1: 'h1', Digit2: 'h2', Digit3: 'h3', Digit0: 'body' } as const)[
        event.code
      ];
      if (block) run(() => this.format(block));
    } else if (event.shiftKey) {
      const block = ({ Digit7: 'number', Digit8: 'bullet', Digit9: 'task' } as const)[event.code];
      if (block) run(() => this.format(block));
      else if (key === 'z') run(() => this.step(this.redoStack, this.undoStack));
    } else if (key === 'b') run(() => this.format('bold'));
    else if (key === 'i') run(() => this.format('italic'));
    else if (key === 'z') run(() => this.step(this.undoStack, this.redoStack));
  }

  private click(event: MouseEvent) {
    const marker = (event.target as Element).closest('.ln-task .md-marker');
    if (!marker) return;
    const index = this.lineNodes.findIndex((node) => node.contains(marker));
    const lines = this.text.split('\n');
    lines[index] = lines[index].replace(/\[([ x])\]/, (_, mark) => (mark === 'x' ? '[ ]' : '[x]'));
    this.commit(lines.join('\n'), this.lastSelection);
  }

  // Caret, as offsets in the text

  private get lineNodes() {
    return Array.from(this.root.childNodes);
  }
  private get selection(): Selection2 {
    return this.readSelection() ?? this.lastSelection;
  }

  private readSelection(): Selection2 | null {
    const selection = getSelection();
    if (!selection?.rangeCount) return null;
    const range = selection.getRangeAt(0);
    if (!this.root.contains(range.startContainer) || !this.root.contains(range.endContainer))
      return null;
    return [
      this.offset(range.startContainer, range.startOffset),
      this.offset(range.endContainer, range.endOffset),
    ];
  }

  private offset(node: Node, position: number): number {
    const lines = this.lineNodes;
    const index = node === this.root ? position : lines.findIndex((line) => line.contains(node));
    const before = lines
      .slice(0, index)
      .reduce((sum, line) => sum + (line.textContent ?? '').length + 1, 0);
    if (node === this.root) return index >= lines.length ? Math.max(0, before - 1) : before;
    const range = document.createRange();
    range.setStart(lines[index], 0);
    range.setEnd(node, position);
    return before + range.toString().length;
  }

  private placeSelection([start, end]: Selection2) {
    getSelection()?.setBaseAndExtent(...this.point(start), ...this.point(end));
  }

  private point(offset: number): [Node, number] {
    let left = offset;
    for (const line of this.lineNodes) {
      const length = (line.textContent ?? '').length;
      if (left > length) {
        left -= length + 1;
        continue;
      }
      const walker = document.createTreeWalker(line, NodeFilter.SHOW_TEXT);
      while (walker.nextNode()) {
        const size = walker.currentNode.textContent!.length;
        // At a marker's end, prefer the text after it, so typing gets the text's style.
        const isMarker = walker.currentNode.parentElement?.classList.contains('md-marker');
        if (left < size || (left === size && !isMarker)) return [walker.currentNode, left];
        left -= size;
      }
      return line.lastChild instanceof Element && line.lastChild.tagName !== 'BR'
        ? [line.lastChild, 0]
        : [line, 0];
    }
    return [this.root, this.root.childNodes.length];
  }
}
