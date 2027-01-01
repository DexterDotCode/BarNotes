import { notes as sampleNotes } from '../data/site';
import { wordCount, type Block } from '../lib/markdown';
import { NoteEditor } from './editor';

const find = <T extends HTMLElement>(selector: string) => document.querySelector<T>(selector)!;
const panel = find('#panel');
const statusItem = find<HTMLButtonElement>('#status-item');
const pinButton = find<HTMLButtonElement>('#pin');
const styleButton = find<HTMLButtonElement>('#style-button');
const styleMenu = find('#style-menu');
const words = find('#words');
const desktop = find('#desktop');
const status = find('#panel-status');

const editor = new NoteEditor(find('#editor'), sampleNotes.at(-1)!, () => {
  words.textContent = wordCount(editor.text);
  wake();
});

// The page follows the app's Panel session: a click elsewhere on the desktop closes the note
// unless it is pinned, and closing it always unpins it.

let isOpen = true;
let isPinned = false;
let isFloating = false;
let opener: HTMLElement = statusItem;

function isDesktopInView() {
  const { top, bottom } = desktop.getBoundingClientRect();
  return bottom > 200 && top < innerHeight - 200;
}

function float() {
  const focused = document.activeElement;
  opener = focused instanceof HTMLElement && focused !== document.body ? focused : statusItem;
  isFloating = true;
  isOpen = false;
  update({ instant: true });
  panel.getBoundingClientRect();
  open();
}

function dock() {
  if (isOpen || !isFloating) return;
  isFloating = false;
  opener = statusItem;
  isOpen = true;
  update({ instant: true });
}

function update({ instant = false } = {}) {
  panel.classList.toggle('is-instant', instant);
  panel.classList.toggle('is-floating', isFloating);
  panel.classList.toggle('is-closed', !isOpen);
  statusItem.setAttribute('aria-expanded', String(isOpen));
  pinButton.setAttribute('aria-pressed', String(isPinned));
}

function open({ instant = false } = {}) {
  isOpen = true;
  update({ instant });
  wake();
  // On touch, focusing would raise the keyboard over the note.
  if (!matchMedia('(pointer: coarse)').matches) editor.focus();
}

function close({ instant = false } = {}) {
  const hadFocus = panel.contains(document.activeElement);
  isOpen = false;
  isPinned = false;
  closeMenu();
  update({ instant });
  if (hadFocus) opener.focus({ preventScroll: true });
  if (isFloating) setTimeout(dock, instant ? 0 : 240);
}

export function toggle(options: { instant?: boolean } = {}) {
  if (!isFloating && !isDesktopInView()) float();
  else if (isOpen) close(options);
  else open(options);
}

statusItem.addEventListener('click', (event) => toggle({ instant: event.detail === 0 }));
pinButton.addEventListener('click', () => {
  isPinned = !isPinned;
  update();
  status.textContent = isPinned ? 'Pinned. The note stays open.' : 'Unpinned.';
});

document.addEventListener('pointerdown', (event) => {
  const target = event.target as Element;
  if (!styleMenu.hidden && !target.closest('#style-menu, #style-button')) closeMenu();
  if (!isOpen || isPinned || target.closest('#panel, #status-item, #hotkey')) return;
  if (isFloating || target.closest('#desktop')) close();
});

document.addEventListener('keydown', (event) => {
  if (event.code === 'KeyB' && event.altKey && (event.metaKey || event.ctrlKey)) {
    event.preventDefault();
    if (!event.repeat) toggle({ instant: true });
  } else if (event.key === 'Escape') {
    if (!styleMenu.hidden) closeMenu({ refocus: true });
    else if (isOpen && (isFloating || panel.contains(document.activeElement)))
      close({ instant: true });
  }
});

// The bars fade 2.5 seconds after the last movement or key, once the visitor has used the note.

let idleTimer = 0;
let hasBeenUsed = false;

function wake() {
  panel.classList.remove('is-idle');
  clearTimeout(idleTimer);
  if (!hasBeenUsed || matchMedia('(hover: none)').matches) return;
  idleTimer = window.setTimeout(() => {
    if (styleMenu.hidden && !panel.querySelector('.capsule:hover')) panel.classList.add('is-idle');
  }, 2500);
}

for (const type of ['pointermove', 'pointerdown', 'keydown', 'focusin', 'pointerleave']) {
  panel.addEventListener(type, () => {
    hasBeenUsed = true;
    wake();
  });
}

// Format bar

const menuItems = Array.from(styleMenu.querySelectorAll<HTMLButtonElement>('[role="menuitem"]'));

function closeMenu({ refocus = false } = {}) {
  styleMenu.hidden = true;
  styleButton.setAttribute('aria-expanded', 'false');
  if (refocus) styleButton.focus();
}

styleButton.addEventListener('click', () => {
  styleMenu.hidden = !styleMenu.hidden;
  styleButton.setAttribute('aria-expanded', String(!styleMenu.hidden));
  if (!styleMenu.hidden) menuItems[0].focus();
});

styleMenu.addEventListener('keydown', (event) => {
  const index = menuItems.indexOf(document.activeElement as HTMLButtonElement);
  const next = { ArrowDown: index + 1, ArrowUp: index - 1, Home: 0, End: menuItems.length - 1 }[
    event.key
  ];
  if (next !== undefined) {
    event.preventDefault();
    menuItems.at(next % menuItems.length)!.focus();
  } else if (event.key === 'Tab') closeMenu();
});

for (const button of panel.querySelectorAll<HTMLButtonElement>('[data-format]')) {
  // Keeps the selection in the note while a button is pressed.
  button.addEventListener('pointerdown', (event) => event.preventDefault());
  button.addEventListener('click', () => {
    closeMenu();
    editor.format(button.dataset.format as Block | 'bold' | 'italic');
  });
}

find('#copy').addEventListener('click', async () => {
  try {
    await navigator.clipboard.writeText(editor.text);
    words.textContent = 'Copied';
    status.textContent = 'Note copied as Markdown.';
  } catch {
    words.textContent = 'Could not copy';
    status.textContent = 'Could not copy. Select the text and copy it instead.';
  }
  setTimeout(() => {
    words.textContent = wordCount(editor.text);
  }, 1600);
});
