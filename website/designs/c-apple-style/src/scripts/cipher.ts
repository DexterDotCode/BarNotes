import { seal } from '../lib/seal';

const canvas = document.querySelector<HTMLCanvasElement>('#cipher')!;
const input = document.querySelector<HTMLInputElement>('#secret')!;
const context = canvas.getContext('2d')!;
const cell = { width: 15, height: 25 };

let size = { width: 0, height: 0 };
let columns = 0;
let rows = 0;
let sealed = '';
let light = { x: 0, y: 0 };
let isResting = true;
let frame = 0;

function draw() {
  frame = 0;
  const { width, height } = size;
  const radius = Math.min(210, width * 0.4);
  if (isResting) light = { x: width / 2, y: height / 2 };
  const plain = `${input.value.trim() || 'Nothing yet.'}   `;
  const stride = Math.max(plain.length, 1);
  context.clearRect(0, 0, width, height);
  context.textAlign = 'center';
  context.textBaseline = 'middle';
  const left = (width - columns * cell.width) / 2 + cell.width / 2;
  for (let row = 0; row < rows; row++) {
    const y = row * cell.height + cell.height / 2;
    const edge = Math.min(1, Math.min(y, height - y) / 70);
    for (let column = 0; column < columns; column++) {
      const x = left + column * cell.width;
      const glow = 1 - Math.hypot(x - light.x, y - light.y) / radius;
      const isLit = glow > 0;
      const index = row * columns + column;
      const shift = Math.floor(columns / 2 - input.value.length / 2);
      const letter =
        plain[(((column - shift + (row - Math.floor(rows / 2)) * 7) % stride) + stride) % stride];
      context.font = isLit
        ? '600 17px ui-monospace, "SF Mono", Menlo, monospace'
        : '400 14px ui-monospace, "SF Mono", Menlo, monospace';
      context.fillStyle = isLit
        ? `rgb(245 245 247 / ${Math.min(1, 0.25 + glow * 1.6)})`
        : `rgb(66 66 69 / ${edge})`;
      context.fillText(isLit ? letter : sealed[index % sealed.length], x, y);
    }
  }
}

const schedule = () => {
  frame ||= requestAnimationFrame(draw);
};

async function encrypt() {
  let text = '';
  while (text.length < Math.max(columns * rows, 1)) {
    const block = await seal(input.value);
    text += block.replaceAll(' ', '');
  }
  sealed = text;
  schedule();
}

new ResizeObserver(([entry]) => {
  const scale = Math.min(devicePixelRatio, 2);
  size = { width: entry.contentRect.width, height: entry.contentRect.height };
  canvas.width = size.width * scale;
  canvas.height = size.height * scale;
  context.setTransform(scale, 0, 0, scale, 0, 0);
  columns = Math.floor(size.width / cell.width);
  rows = Math.floor(size.height / cell.height);
  void encrypt();
}).observe(canvas);

canvas.addEventListener('pointermove', (event) => {
  isResting = false;
  light = { x: event.offsetX, y: event.offsetY };
  schedule();
});
canvas.addEventListener('pointerleave', () => {
  isResting = true;
  schedule();
});
input.addEventListener('input', () => void encrypt());
