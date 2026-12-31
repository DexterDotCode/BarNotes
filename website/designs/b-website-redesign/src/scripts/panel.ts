import { openingNote } from '../data/site';
import { wordCount, type Block } from '../lib/markdown';
import { NoteEditor } from './editor';

const find = <T extends HTMLElement>(selector: string) => document.querySelector<T>(selector)!;
const panel = find('#panel');
const inner = find('#panel-inner');
const scroller = find('#panel-scroll');
const opening = find('#top');
const openingWords = find('#opening-words');
const caption = find('#opening-caption');
const menubar = find('#menubar');
const statusItem = find<HTMLButtonElement>('#status-item');
const pinButton = find<HTMLButtonElement>('#pin');
const words = find('#words');
const status = find('#panel-status');
const reducedMotion = matchMedia('(prefers-reduced-motion: reduce)');

const editor = new NoteEditor(find('#editor'), openingNote, () => { words.textContent = wordCount(editor.text); });

// The pull back. The note is laid out once, at its real size. Scroll sets how far in we
// are, as a scale around one fixed point, so it can stop or turn round at any moment.

const clamp = (value: number, low = 0, high = 1) => Math.min(high, Math.max(low, value));
const mix = (from: number, to: number, amount: number) => from + (to - from) * amount;

let real = { x: 0, y: 0, width: 420, height: 500 };
let close = { scale: 6, x: 0, y: 0 };
let view = { width: 0, height: 0 };
let progress = 0;

function measure() {
  view = { width: document.documentElement.clientWidth, height: find('.desktop').clientHeight };
  const isPhone = view.width <= 720;
  const bar = menubar.offsetHeight;
  const icon = statusItem.getBoundingClientRect();
  const width = Math.min(420, view.width - 24);
  const height = Math.min(isPhone ? view.height * 0.48 : 500, view.height - bar - 24);
  const x = clamp(icon.left + icon.width / 2 - width / 2, 12, view.width - width - 12);
  real = { x, y: bar + 6, width, height };
  panel.style.setProperty('--from', `${icon.left + icon.width / 2 - x}px`);
  inner.style.width = `${width}px`;
  inner.style.height = `${height}px`;

  // Frame the first line of the note, whatever it says by now.
  inner.style.transform = 'none';
  const origin = inner.getBoundingClientRect();
  const line = inner.querySelector('#editor > :first-child')!;
  const range = document.createRange();
  range.selectNodeContents(line.querySelector('.md-text') ?? line);
  const box = range.getBoundingClientRect();
  const drawn = panel.getBoundingClientRect().width / (panel.offsetWidth || 1) || 1;
  const head = { x: (box.left - origin.left) / drawn, y: (box.top - origin.top) / drawn, width: Math.max(80, box.width / drawn), height: Math.max(20, box.height / drawn) };
  const gutter = parseFloat(getComputedStyle(menubar).paddingLeft);
  const scale = Math.max(1, Math.min((view.width - 2 * gutter) / (head.width * 1.03), (view.height * 0.5) / head.height));
  const top = isPhone ? bar + 44 : bar + (view.height * 0.7 - bar - head.height * scale) / 2;
  close = { scale, x: gutter - head.x * scale, y: Math.max(bar + 12, top) - head.y * scale };
}

function draw() {
  const travel = opening.offsetHeight - view.height;
  const raw = clamp(scrollY / (travel * 0.82));
  // With reduced motion there is no zoom: the page cuts from one framing to the other.
  progress = reducedMotion.matches ? Number(raw > 0.45) : raw * raw * (3 - 2 * raw);
  // An even zoom multiplies the scale by the same amount for each step of scroll.
  const scale = close.scale ** (1 - progress);
  const amount = close.scale === 1 ? progress : (close.scale - scale) / (close.scale - 1);

  const left = mix(0, real.x, amount);
  const top = mix(0, real.y, amount);
  const isReal = progress > 0.995;
  const rest = clamp((progress - 0.7) / 0.25);
  Object.assign(panel.style, {
    inset: 'auto', left: `${left}px`, top: `${top}px`,
    width: `${mix(view.width, real.width, amount)}px`, height: `${mix(view.height, real.height, amount)}px`,
    borderRadius: `${mix(0, 18, clamp(amount * 4))}px`,
  });
  panel.style.setProperty('--rest', String(rest));
  inner.style.transform = isReal ? 'none' : `translate(${mix(close.x, real.x, amount) - left}px, ${mix(close.y, real.y, amount) - top}px) scale(${scale})`;
  panel.classList.toggle('is-real', isReal);
  if (!isReal) scroller.scrollTop = 0;

  const wordsLeft = clamp(1 - raw * 5);
  openingWords.style.opacity = String(wordsLeft);
  openingWords.style.visibility = wordsLeft ? 'visible' : 'hidden';
  caption.style.opacity = String(clamp((progress - 0.72) / 0.24));
  menubar.classList.toggle('is-clear', progress < 0.01);
}

// Open, close and pin. Past the opening the note closes, as the app does when you turn to
// something else, unless it is pinned. The pencil or the hotkey brings it back anywhere.

let isPinned = false;
let chosen: boolean | null = null;
let wasInOpening = true;

const isInOpening = () => scrollY < opening.offsetHeight - view.height * 0.8;
const isOpen = () => progress < 0.995 || isPinned || (chosen ?? isInOpening());

function update({ instant = false } = {}) {
  const inOpening = isInOpening();
  if (inOpening !== wasInOpening) { chosen = null; wasInOpening = inOpening; }
  const open = isOpen();
  panel.classList.toggle('is-instant', instant);
  if (panel.classList.contains('is-closed') === open) {
    if (!open && panel.contains(document.activeElement)) statusItem.focus({ preventScroll: true });
    panel.classList.toggle('is-closed', !open);
  }
  statusItem.setAttribute('aria-expanded', String(open));
}

function setOpen(open: boolean, options: { instant?: boolean } = {}) {
  // Up close the note is the page itself, so go to where it is an app first.
  if (progress < 0.995) {
    scrollTo({ top: (opening.offsetHeight - view.height) * 0.9, behavior: reducedMotion.matches ? 'instant' : 'smooth' });
    return;
  }
  chosen = open;
  if (!open) setPinned(false);
  update(options);
  // On touch, focusing would raise the keyboard over the note.
  if (open && !matchMedia('(pointer: coarse)').matches) editor.focus();
}

function setPinned(pinned: boolean) {
  if (pinned === isPinned) return;
  isPinned = pinned;
  if (!pinned) chosen = isOpen() || panel.contains(document.activeElement);
  pinButton.setAttribute('aria-pressed', String(pinned));
  pinButton.setAttribute('aria-label', pinned ? 'Unpin note' : 'Pin note');
  status.textContent = pinned ? 'Pinned. The note stays while you scroll.' : 'Unpinned.';
}

statusItem.addEventListener('click', (event) => setOpen(!isOpen(), { instant: event.detail === 0 }));
pinButton.addEventListener('click', () => { setPinned(!isPinned); chosen = true; update(); });

document.addEventListener('pointerdown', (event) => {
  if (isInOpening() || isPinned || !isOpen()) return;
  if (!(event.target as Element).closest('#panel, #status-item')) { chosen = false; update(); }
});

document.addEventListener('keydown', (event) => {
  if (event.code === 'KeyB' && event.altKey && (event.metaKey || event.ctrlKey)) {
    event.preventDefault();
    setOpen(!isOpen(), { instant: true });
  } else if (event.key === 'Escape' && progress > 0.995 && isOpen() && (isInOpening() || panel.contains(document.activeElement))) {
    setOpen(false, { instant: true });
  }
});

for (const button of panel.querySelectorAll<HTMLButtonElement>('[data-format]')) {
  // Keeps the selection in the note while a button is pressed.
  button.addEventListener('pointerdown', (event) => event.preventDefault());
  button.addEventListener('click', () => editor.format(button.dataset.format as Block | 'bold' | 'italic'));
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
  setTimeout(() => { words.textContent = wordCount(editor.text); }, 1600);
});

let frame = 0;
const schedule = () => { frame ||= requestAnimationFrame(() => { frame = 0; draw(); update(); }); };
const layout = () => { measure(); draw(); update({ instant: true }); };
addEventListener('scroll', schedule, { passive: true });
addEventListener('resize', layout);
reducedMotion.addEventListener('change', layout);
// A new font changes how wide the headline is, once now and again if its file arrives later.
document.fonts.addEventListener('loadingdone', layout);
new MutationObserver(layout).observe(document.documentElement, { attributeFilter: ['data-font'] });
layout();
panel.classList.add('is-ready');
