import { deletedNotes, demos, notes as sampleNotes, pinnedNote } from '../data/site';
import { plainText, renderNote, summary, wordCount, type Block } from '../lib/markdown';
import { seal } from '../lib/seal';
import { NoteEditor } from './editor';

const find = <T extends HTMLElement>(selector: string) => document.querySelector<T>(selector)!;
const root = document.documentElement;
const reducedMotion = matchMedia('(prefers-reduced-motion: reduce)');
const stacked = matchMedia('(max-width: 834px)');

// The live note

const panel = find('#panel');
const dock = find('#dock');
const slot = find('#slot');
const icon = find('#status-item');
const pinButton = find('#pin');
const pinState = find('#pin-state');
const pinHere = find('#pin-here');
const words = find('#words');

const notes = [...sampleNotes];
const deleted = [...deletedNotes];
let current = notes.length - 1;
let isOpen = true;
let isPinned = false;
/** Whether the page is at the opening, where the note is open unless the visitor closed it. */
let isAtTop = true;
let wasClosedByHand = false;
/** Where the page was when the note was opened further down. */
let openedAt = 0;

const editor = new NoteEditor(find('#editor'), notes[current], () => {
  notes[current] = editor.text;
  words.textContent = wordCount(editor.text);
});

function showNote(index: number) {
  current = index;
  editor.load(notes[index]);
  showPosition();
}
function showPosition() { find('#position').textContent = `${current + 1} / ${notes.length}`; }

function setOpen(open: boolean) {
  if (open) place();
  isOpen = open;
  if (open) openedAt = scrollY;
  if (!open) setPinned(false);
  if (!open && panel.contains(document.activeElement)) icon.focus({ preventScroll: true });
  panel.toggleAttribute('data-closed', !open);
  icon.setAttribute('aria-expanded', String(open));
}

function setPinned(pinned: boolean) {
  isPinned = pinned;
  pinButton.setAttribute('aria-pressed', String(pinned));
  pinButton.setAttribute('aria-label', pinned ? 'Unpin' : 'Pin');
  pinButton.title = pinned ? 'Unpin' : 'Pin';
  pinHere.textContent = pinned ? 'Unpin the live note' : 'Pin the live note';
  pinState.textContent = pinned ? 'Pinned. Scroll on, it follows you.' : '';
  if (pinned) place();
}

/** On a narrow screen the note is part of the opening and scrolls away with it, unless it is pinned. */
function place() {
  const home = stacked.matches && isAtTop && !isPinned ? slot : dock;
  if (panel.parentElement !== home) {
    const hadFocus = panel.contains(document.activeElement);
    home.append(panel);
    if (hadFocus) editor.focus();
  }
  const box = icon.getBoundingClientRect();
  const width = panel.offsetWidth;
  const left = home === slot ? slot.getBoundingClientRect().right - width : dock.getBoundingClientRect().right - parseFloat(getComputedStyle(dock).paddingRight) - width;
  panel.style.setProperty('--icon-x', `${box.left + box.width / 2 - left}px`);
}

function scrolled() {
  const limit = stacked.matches ? slot.offsetTop + slot.offsetHeight - 60 : 260;
  const atTop = scrollY < limit;
  if (atTop !== isAtTop) {
    isAtTop = atTop;
    if (isPinned) return;
    if (atTop) { if (!wasClosedByHand) setOpen(true); }
    else setOpen(false);
  } else if (!atTop && isOpen && !isPinned && Math.abs(scrollY - openedAt) > 320) setOpen(false);
}

function toggle() {
  const willOpen = !isOpen;
  wasClosedByHand = !willOpen;
  setOpen(willOpen);
}

icon.addEventListener('click', () => { toggle(); if (isOpen && !matchMedia('(pointer: coarse)').matches) editor.focus(); });
find('#caps').addEventListener('click', toggle);
pinButton.addEventListener('click', () => { setPinned(!isPinned); if (!isPinned && !isAtTop) openedAt = scrollY; });
pinHere.addEventListener('click', () => {
  if (isPinned) return setOpen(false);
  showNote(pinnedNote);
  setPinned(true);
  setOpen(true);
});
addEventListener('scroll', scrolled, { passive: true });
addEventListener('resize', () => { if (isOpen) place(); });

/** Like the app, an unpinned note closes when the visitor turns to something else. */
document.addEventListener('pointerdown', ({ target }) => {
  if (!isOpen || isPinned || isAtTop || !(target instanceof Element)) return;
  if (!target.closest('#panel, #status-item, #caps, #pin-here, #results, .fan, .papers-end')) setOpen(false);
});

find('#block').addEventListener('change', ({ target }) => editor.format((target as HTMLSelectElement).value as Block));
document.querySelectorAll<HTMLElement>('[data-format]').forEach((button) => {
  button.addEventListener('pointerdown', (event) => event.preventDefault());
  button.addEventListener('click', () => editor.format(button.dataset.format as Block | 'bold' | 'italic'));
});
find('#copy').addEventListener('click', async () => {
  let message = 'Copied';
  try { await navigator.clipboard.writeText(editor.text); } catch { message = 'Couldn’t copy'; }
  words.textContent = message;
  setTimeout(() => { words.textContent = wordCount(editor.text); }, 1600);
});

const caps = [...document.querySelectorAll<HTMLElement>('[data-key]')];
const light = (key: string, isDown: boolean) => caps.find((cap) => cap.dataset.key === key)?.toggleAttribute('data-down', isDown);
addEventListener('keydown', (event) => {
  light(event.key, true);
  light(event.code, true);
  if (event.altKey && event.metaKey && event.code === 'KeyB') { event.preventDefault(); if (!event.repeat) toggle(); }
  if (event.key === 'Escape' && isOpen && !event.isComposing && !document.querySelector(':popover-open') && (isPinned || panel.contains(document.activeElement) || !isAtTop)) {
    wasClosedByHand = isAtTop;
    setOpen(false);
  }
});
// macOS sends no keyup for a letter held with Command, so any release clears every cap.
addEventListener('keyup', () => caps.forEach((cap) => cap.removeAttribute('data-down')));
addEventListener('blur', () => caps.forEach((cap) => cap.removeAttribute('data-down')));

// The note drops out of its icon once, when the page opens.
isAtTop = scrollY < 260;
if (reducedMotion.matches || !isAtTop) setOpen(isAtTop);
else {
  place();
  panel.style.transition = 'none';
  panel.setAttribute('data-closed', '');
  panel.getBoundingClientRect();
  panel.style.transition = '';
  setTimeout(() => setOpen(true), 250);
}

// Writing: each row types its example through the same Markdown code as the live note

const demo = find('#demo .note');
const demoButtons = [...document.querySelectorAll<HTMLButtonElement>('[data-demo]')];
let run = 0;

async function play(index: number) {
  const mine = ++run;
  const wait = (time: number) => new Promise((done) => setTimeout(done, time));
  const { start, type = '', end } = demos[index];
  const draw = (text: string, isTyping: boolean) => {
    demo.innerHTML = renderNote(text);
    const lines = demo.querySelectorAll('.ln');
    if (isTyping) (lines[lines.length - 1].querySelector('.md-text') ?? lines[lines.length - 1]).classList.add('typing');
  };
  if (reducedMotion.matches) return draw(end || start + type, false);
  draw(start, Boolean(type));
  await wait(400);
  if (!type) {
    await wait(500);
    if (mine === run) moveLine(end);
    return;
  }
  for (let count = 1; count <= type.length; count++) {
    if (mine !== run) return;
    // "[] " is what a person types for a task. The rest of its marker comes with the space.
    const task = type.startsWith('- [ ] ', count - 1);
    if (task) for (const typed of ['[', '[]']) { draw(start + type.slice(0, count - 1) + typed, true); await wait(110); if (mine !== run) return; }
    if (task) count += 5;
    draw(start + type.slice(0, count), true);
    await wait(type[count - 1] === '\n' ? 200 : /[#\-*\]\d.]/.test(type[count - 1]) ? 70 : 24);
  }
  if (mine === run) draw(start + type, false);
}

/** Swaps the third and fourth lines, each sliding from where the other one was. */
function moveLine(end: string) {
  const height = demo.children[3].getBoundingClientRect().top - demo.children[2].getBoundingClientRect().top;
  demo.innerHTML = renderNote(end);
  const timing = { duration: 440, easing: 'cubic-bezier(0.2, 0, 0, 1)' };
  demo.children[2].animate([{ translate: `0 ${height}px` }, { translate: '0' }], timing);
  demo.children[3].animate([{ translate: `0 ${-height}px` }, { translate: '0' }], timing);
}

demoButtons.forEach((button, index) => button.addEventListener('click', () => {
  demoButtons.forEach((other) => {
    other.setAttribute('aria-expanded', String(other === button));
    other.closest('.look-item')!.toggleAttribute('data-open', other === button);
  });
  play(index);
}));
new IntersectionObserver(([entry], observer) => {
  if (!entry.isIntersecting) return;
  observer.disconnect();
  if (run === 0) play(0);
}, { threshold: 0.6 }).observe(demo);

// Search

const query = find<HTMLInputElement>('#query');
const results = find('#results');
const found = find('#found');

/** The text with each match marked, built from text nodes, so note text is never read as HTML. */
function marked(text: string, term: string) {
  const parts: (string | Node)[] = [];
  const lower = text.toLowerCase();
  let from = 0;
  for (let at = lower.indexOf(term); term && at >= 0; at = lower.indexOf(term, from)) {
    const mark = document.createElement('mark');
    mark.textContent = text.slice(at, at + term.length);
    parts.push(text.slice(from, at), mark);
    from = at + term.length;
  }
  parts.push(text.slice(from));
  return parts;
}

function search() {
  const term = query.value.trim().toLowerCase();
  const inDeleted = find<HTMLInputElement>('[name="filter"][value="deleted"]').checked;
  const rows = (inDeleted ? deleted : notes)
    .map((text, index) => ({ ...summary(text), index, text: plainText(text).toLowerCase() }))
    .filter(({ text }) => text.includes(term)).reverse();
  results.replaceChildren(...rows.map(({ title, snippet, index }) => {
    const item = document.createElement('li');
    const row = document.createElement(inDeleted ? 'div' : 'button');
    const words = inDeleted ? document.createElement('div') : row;
    const name = document.createElement('b');
    const rest = document.createElement('span');
    // Start the snippet near the match, so a match further in still shows.
    const at = snippet.toLowerCase().indexOf(term);
    name.append(...marked(title || 'New note', term));
    rest.append(...marked(at > 30 ? `…${snippet.slice(at - 16)}` : snippet, term));
    words.append(name, rest);
    if (inDeleted) {
      const restore = document.createElement('button');
      restore.type = 'button';
      restore.textContent = 'Restore';
      restore.dataset.restore = String(index);
      row.className = 'gone';
      row.append(words, restore);
    } else row.dataset.note = String(index);
    item.append(row);
    return item;
  }));
  found.textContent = rows.length === 0 ? (term ? `No note says “${query.value.trim()}”` : 'Nothing here') : `${rows.length} ${rows.length === 1 ? 'note' : 'notes'}`;
}
query.addEventListener('input', search);
query.addEventListener('focus', search);
document.querySelectorAll('[name="filter"]').forEach((input) => input.addEventListener('change', search));
results.addEventListener('click', ({ target }) => {
  const button = (target as Element).closest<HTMLElement>('button');
  if (button?.dataset.note) {
    showNote(Number(button.dataset.note));
    setOpen(true);
  } else if (button?.dataset.restore) {
    notes.push(...deleted.splice(Number(button.dataset.restore), 1));
    showPosition();
    search();
    found.textContent = 'Restored to Notes';
    query.focus({ preventScroll: true });
    found.textContent = 'Restored to Notes';
  }
});

// Papers and fonts change every note on the page

document.querySelectorAll<HTMLInputElement>('[name="paper"], [name="font"]').forEach((input) => {
  const apply = () => {
    root.dataset[input.name] = input.value;
    if (input.name === 'paper') find('#paper-name').textContent = input.value;
  };
  input.addEventListener('change', apply);
  if (input.checked) apply(); // a reload can bring back an earlier choice
});

// Privacy: every letter gives completely different bytes

const secret = find<HTMLTextAreaElement>('#secret');
let sealing = 0;
secret.addEventListener('input', async () => {
  const mine = ++sealing;
  const bytes = await seal(secret.value);
  if (mine === sealing) find('#sealed').textContent = bytes;
});

// The phone menu closes once a link is chosen
find('#menu').addEventListener('click', ({ target }) => { if ((target as Element).closest('a')) find('#menu').hidePopover(); });
