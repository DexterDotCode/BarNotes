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

const LINGER = 380;

interface Letter {
  el: HTMLElement;
  natural: number;
  on: boolean;
  held: boolean;
  leftAt: number;
  icon?: string;
  img?: HTMLImageElement;
}

const host = document.querySelector<HTMLElement>('[data-icon-headline]');
const reduced = matchMedia('(prefers-reduced-motion: reduce)');
if (host) setup(host);

function setup(host: HTMLElement) {
  const letters: Letter[] = [...host.querySelectorAll<HTMLElement>('[data-letter]')].map((el) => ({
    el,
    natural: 0,
    on: false,
    held: false,
    leftAt: 0,
  }));
  let em = 0;
  let queue: string[] = [];
  let pointer: { x: number; y: number } | null = null;
  let frame = 0;

  function measure() {
    for (const l of letters) l.el.style.removeProperty('--w');
    em = parseFloat(getComputedStyle(host).fontSize);
    for (const l of letters) l.natural = l.el.getBoundingClientRect().width;
    for (const l of letters) l.el.style.setProperty('--w', `${width(l)}px`);
  }

  const narrow = () => innerWidth <= 734;

  function width(l: Letter) {
    const grows = l.on && !narrow();
    return grows ? Math.max(l.natural, em * 0.84) : l.natural;
  }

  function nextIcon() {
    if (!queue.length) queue = [...icons].sort(() => Math.random() - 0.5);
    const showing = new Set(letters.filter((l) => l.on).map((l) => l.icon));
    const free = queue.findIndex((icon) => !showing.has(icon));
    return queue.splice(Math.max(free, 0), 1)[0]!;
  }

  function show(l: Letter, held = false) {
    if (l.on) return;
    l.icon = nextIcon();
    if (!l.img) {
      l.img = new Image();
      l.img.alt = '';
      l.img.draggable = false;
      l.el.append(l.img);
    }
    l.img.src = l.icon;
    l.img.style.setProperty('--from', `${Math.random() * 80 - 40}deg`);
    l.img.style.setProperty('--to', `${Math.random() * 18 - 9}deg`);
    l.img.getBoundingClientRect();
    l.on = true;
    l.held = held;
    l.leftAt = 0;
    l.el.classList.add('is-icon');
    l.el.style.setProperty('--w', `${width(l)}px`);
  }

  function hide(l: Letter) {
    l.on = false;
    l.held = false;
    l.el.classList.remove('is-icon');
    l.el.style.setProperty('--w', `${l.natural}px`);
  }

  function update(now: number) {
    frame = 0;
    const radius = em * 0.75;
    const boxes = letters.map((l) => l.el.getBoundingClientRect());
    let waiting = false;
    letters.forEach((l, i) => {
      if (l.held) return;
      const b = boxes[i]!;
      const near =
        pointer &&
        Math.hypot(b.left + b.width / 2 - pointer.x, b.top + b.height / 2 - pointer.y) < radius;
      if (near) {
        l.leftAt = 0;
        show(l);
      } else if (l.on) {
        l.leftAt ||= now;
        if (now - l.leftAt > LINGER) hide(l);
        else waiting = true;
      }
    });
    if (waiting) schedule();
  }
  function schedule() {
    if (!reduced.matches) frame ||= requestAnimationFrame(update);
  }

  const track = (e: PointerEvent) => {
    pointer = { x: e.clientX, y: e.clientY };
    schedule();
  };
  const leave = () => {
    pointer = null;
    schedule();
  };
  const area = host.closest('section') ?? host;
  area.addEventListener('pointermove', track);
  area.addEventListener('pointerdown', track);
  area.addEventListener('pointerleave', leave);
  area.addEventListener('pointercancel', leave);
  window.addEventListener('scroll', leave, { passive: true });

  function entrance() {
    if (reduced.matches || pointer) return;
    const candidates = narrow() ? letters.filter((l) => l.natural > em * 0.5) : letters;
    const step = candidates.length / 5;
    for (let i = 0; i < 5; i++) {
      const l = candidates[Math.floor(i * step + Math.random() * Math.max(step - 1, 0))]!;
      setTimeout(() => show(l, true), i * 110);
      setTimeout(() => l.held && hide(l), i * 110 + 1100);
    }
  }

  if (!reduced.matches) {
    for (const source of icons) new Image().src = source;
  }

  void document.fonts.ready.then(() => {
    measure();
    setTimeout(entrance, 700);
  });
  let lastWidth = innerWidth;
  window.addEventListener('resize', () => {
    if (innerWidth === lastWidth) return;
    lastWidth = innerWidth;
    measure();
  });
}

export {};
