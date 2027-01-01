const icons = [
  'memo',
  'pushpin',
  'search',
  'lock',
  'check',
  'pencil',
  'palette',
  'idea',
  'keyboard',
  'notepad',
  'key',
  'laptop',
  'bookmark',
  'cookie',
].map((name) => `/icons3d/${name}.webp`);

const holdTime = 1100;
const reducedMotion = matchMedia('(prefers-reduced-motion: reduce)');
const headline = document.querySelector<HTMLElement>('[data-icon-headline]')!;
const letters = Array.from(headline.querySelectorAll<HTMLElement>('[data-letter]'));
const shown = new Map<HTMLElement, { icon: HTMLImageElement; timer: number }>();
let next = 0;

const springStiffness = 420;
const springDamping = 22;
const springTime = 500;

function springEasing() {
  const decay = springDamping / 2;
  const frequency = Math.sqrt(springStiffness - decay * decay);
  const points = Array.from({ length: 31 }, (_, index) => {
    const time = ((index / 30) * springTime) / 1000;
    const wave = Math.cos(frequency * time) + (decay / frequency) * Math.sin(frequency * time);
    return (1 - Math.exp(-decay * time) * wave).toFixed(3);
  });
  return `linear(0, ${points.slice(1, -1).join(', ')}, 1)`;
}
const spring = { duration: springTime, easing: springEasing(), fill: 'forwards' } as const;

function hide(letter: HTMLElement) {
  const current = shown.get(letter);
  if (!current) return;
  shown.delete(letter);
  letter.classList.remove('is-icon');
  const { icon } = current;
  const leaving = icon.animate(
    { opacity: 0, transform: 'translateY(-6px) scale(0.3) rotate(12deg)' },
    { duration: 220, easing: 'ease-in', fill: 'forwards' },
  );
  leaving.addEventListener('finish', () => icon.remove());
}

function show(letter: HTMLElement) {
  if (reducedMotion.matches) return;
  const timer = window.setTimeout(() => hide(letter), holdTime);
  const current = shown.get(letter);
  if (current) {
    clearTimeout(current.timer);
    current.timer = timer;
    return;
  }
  const icon = new Image();
  icon.src = icons[next++ % icons.length];
  icon.alt = '';
  icon.draggable = false;
  letter.append(icon);
  letter.classList.add('is-icon');
  shown.set(letter, { icon, timer });
  const tilt = letters.indexOf(letter) % 2 ? 8 : -8;
  icon.animate(
    [
      { opacity: 0, transform: 'translateY(8px) scale(0.2) rotate(-18deg)' },
      { opacity: 1, offset: 0.25 },
      { opacity: 1, transform: `translateY(0) scale(1) rotate(${tilt}deg)` },
    ],
    spring,
  );
}

for (const letter of letters) letter.addEventListener('pointerenter', () => show(letter));

headline.addEventListener('pointermove', (event) => {
  if (event.pointerType === 'mouse') return;
  const letter = document
    .elementFromPoint(event.clientX, event.clientY)
    ?.closest<HTMLElement>('[data-letter]');
  if (letter) show(letter);
});

if (!reducedMotion.matches) {
  for (const source of icons) new Image().src = source;
  const start = Math.floor(letters.length * 0.45);
  letters.slice(start, start + 4).forEach((letter, index) => {
    setTimeout(() => show(letter), 900 + index * 90);
  });
}
export {};
