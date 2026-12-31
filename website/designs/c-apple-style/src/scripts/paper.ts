const root = document.querySelector('#paper')!;
const track = root.querySelector<HTMLElement>('.track')!;
const slots = Array.from(track.querySelectorAll<HTMLElement>('.slot'));
const colours = Array.from(root.querySelectorAll<HTMLInputElement>('[name="colour"]'));
const appearances = Array.from(root.querySelectorAll<HTMLInputElement>('[name="appearance"]'));
const paperName = root.querySelector('#paper-name')!;
const reducedMotion = matchMedia('(prefers-reduced-motion: reduce)');

let chosen = colours.findIndex((colour) => colour.checked);
let gliding = false;

const step = () => slots[0].offsetWidth;
const clamp = (value: number) => Math.min(Math.max(value, 0), slots.length - 1);

function choose(index: number) {
  if (index === chosen) return;
  chosen = index;
  colours[index].checked = true;
  paperName.textContent = colours[index].labels![0].textContent!.trim();
  document.documentElement.dataset.note = colours[index].value;
}

function paint() {
  const position = track.scrollLeft / step();
  slots.forEach((slot, index) => {
    const offset = index - position;
    slot.style.setProperty('--o', offset.toFixed(3));
    slot.style.zIndex = String(100 - Math.round(Math.abs(offset) * 10));
  });
  if (!gliding) choose(clamp(Math.round(position)));
}

function glideTo(index: number, isInstant = reducedMotion.matches) {
  const left = index * step();
  if (Math.abs(track.scrollLeft - left) < 1) return;
  gliding = !isInstant;
  choose(index);
  track.scrollTo({ left, behavior: isInstant ? 'instant' : 'smooth' });
}

track.addEventListener('scroll', () => requestAnimationFrame(paint), { passive: true });
track.addEventListener('scrollend', () => {
  gliding = false;
  paint();
});
for (const type of ['wheel', 'touchstart'])
  track.addEventListener(type, () => (gliding = false), { passive: true });

for (const button of root.querySelectorAll<HTMLButtonElement>('[data-step]'))
  button.addEventListener('click', () => glideTo(clamp(chosen + Number(button.dataset.step))));

colours.forEach((colour, index) => colour.addEventListener('change', () => glideTo(index)));

track.addEventListener('pointerdown', (event) => {
  if (event.pointerType === 'touch' || event.button !== 0) return;
  const from = event.clientX;
  const start = track.scrollLeft;
  let hasMoved = false;
  let velocity = 0;
  let last = { x: from, time: event.timeStamp };
  gliding = false;

  const move = (moved: PointerEvent) => {
    if (!hasMoved && Math.abs(moved.clientX - from) < 4) return;
    hasMoved = true;
    track.classList.add('is-dragging');
    velocity = (last.x - moved.clientX) / Math.max(moved.timeStamp - last.time, 1);
    last = { x: moved.clientX, time: moved.timeStamp };
    track.scrollLeft = start - (moved.clientX - from);
  };
  const end = (ended: PointerEvent) => {
    removeEventListener('pointermove', move);
    removeEventListener('pointerup', end);
    removeEventListener('pointercancel', end);
    if (hasMoved) {
      const coast = ended.timeStamp - last.time < 60 ? velocity * 160 : 0;
      glideTo(clamp(Math.round((track.scrollLeft + coast) / step())));
      setTimeout(() => track.classList.remove('is-dragging'), 500);
      return;
    }
    const cover = document.elementFromPoint(ended.clientX, ended.clientY)?.closest('.slot');
    if (cover) glideTo(slots.indexOf(cover as HTMLElement));
  };
  addEventListener('pointermove', move);
  addEventListener('pointerup', end);
  addEventListener('pointercancel', end);
});

new ResizeObserver(() => {
  track.scrollLeft = chosen * step();
  paint();
}).observe(track);

const saved = document.documentElement.style.colorScheme;
for (const appearance of appearances) {
  if (saved) appearance.checked = appearance.value === saved;
  appearance.addEventListener('change', () => {
    document.documentElement.style.colorScheme = appearance.value;
    document.dispatchEvent(new CustomEvent('appearance'));
    try {
      localStorage.setItem('appearance', appearance.value);
    } catch {
      return;
    }
  });
}
export {};
