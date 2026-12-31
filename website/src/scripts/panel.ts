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
const position = find('#position');
const status = find('#panel-status');
const reducedMotion = matchMedia('(prefers-reduced-motion: reduce)');

/** The visitor's copies of the sample notes. Nothing is stored or sent. */
export const notes = [...sampleNotes];
let current = notes.length - 1;

const editor = new NoteEditor(find('#editor'), notes[current], () => {
  notes[current] = editor.text;
  words.textContent = wordCount(editor.text);
  wake();
  document.dispatchEvent(new CustomEvent('notes:change'));
});

// Opening, closing and pinning. The panel rests in the hero and scrolls away with it.
// Pinning it, or opening it further down the page, makes it float.

let isOpen = true;
let isPinned = false;
let isFloating = false;

const isInHero = () => scrollY < panel.offsetHeight * 0.6;
const isShowing = () => isOpen && (isFloating || isInHero());

function update({ instant = false } = {}) {
  panel.classList.toggle('is-instant', instant);
  panel.classList.toggle('is-floating', isFloating);
  panel.classList.toggle('is-closed', !isOpen);
  if (instant) {
    // Apply the change with transitions off before turning them on again.
    void panel.offsetWidth;
    panel.classList.remove('is-instant');
  }
  pinButton.setAttribute('aria-pressed', String(isPinned));
  pinButton.setAttribute('aria-label', isPinned ? 'Unpin note' : 'Pin note');
  updateStatusItem();
  document.dispatchEvent(new CustomEvent('panel:pin', { detail: isPinned }));
}

function updateStatusItem() {
  statusItem.setAttribute('aria-expanded', String(isShowing()));
}

export function open({ instant = false, focus = true } = {}) {
  if (!isShowing()) {
    // Start from closed at its new place, so it grows out of the menu bar icon.
    isOpen = false;
    isFloating = !isInHero();
    update({ instant: true });
    isOpen = true;
    update({ instant });
  }
  wake();
  // On touch, focusing would raise the keyboard over the note.
  if (focus && !matchMedia('(pointer: coarse)').matches) editor.focus();
}

function close({ instant = false } = {}) {
  const hadFocus = panel.contains(document.activeElement);
  isOpen = false;
  isPinned = false;
  closeMenu();
  update({ instant });
  if (hadFocus) statusItem.focus({ preventScroll: true });
}

function toggle(options: { instant?: boolean } = {}) {
  if (isShowing()) close(options);
  else open(options);
}

export function setPinned(pinned: boolean) {
  if (pinned && !isShowing()) open({ focus: false });
  const top = panel.getBoundingClientRect().top;
  isPinned = pinned;
  if (pinned) isFloating = true;
  else if (isInHero()) isFloating = false;
  update();
  const travel = top - panel.getBoundingClientRect().top;
  if (Math.abs(travel) > 1 && !reducedMotion.matches) {
    panel.animate([{ transform: `translateY(${travel}px)` }, { transform: 'none' }], {
      duration: 350,
      easing: 'cubic-bezier(.23, 1, .32, 1)',
    });
  }
  status.textContent = pinned ? 'Pinned. The note stays while you scroll.' : 'Unpinned.';
  wake();
}

export const pinned = () => isPinned;

export function openNote(index: number) {
  current = index;
  position.textContent = `${index + 1} / ${notes.length}`;
  editor.load(notes[index]);
  panel.querySelector('.scroll')!.scrollTop = 0;
  open();
}

statusItem.addEventListener('click', (event) => toggle({ instant: event.detail === 0 }));
pinButton.addEventListener('click', () => setPinned(!isPinned));

document.addEventListener('pointerdown', (event) => {
  const target = event.target as Element;
  if (!styleMenu.hidden && !target.closest('#style-menu, #style-button')) closeMenu();
  if (
    isFloating &&
    isOpen &&
    !isPinned &&
    !target.closest('#panel, #status-item, [data-opens-panel]')
  ) {
    close();
    // Out of sight, the note goes back to its place in the hero.
    if (!isInHero())
      setTimeout(() => {
        if (!isOpen) {
          isOpen = true;
          isFloating = false;
          update({ instant: true });
        }
      }, 200);
  }
});

document.addEventListener('keydown', (event) => {
  if (event.code === 'KeyB' && event.altKey && (event.metaKey || event.ctrlKey)) {
    event.preventDefault();
    toggle({ instant: true });
  } else if (event.key === 'Escape') {
    if (!styleMenu.hidden) closeMenu({ refocus: true });
    else if (panel.contains(document.activeElement)) close({ instant: true });
  }
});

addEventListener('scroll', updateStatusItem, { passive: true });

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
