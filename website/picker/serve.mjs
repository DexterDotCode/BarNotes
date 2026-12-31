// Serves the component picker and the five built designs.
// Run: node website/picker/serve.mjs  (add --build to rebuild the designs)
import { execFile } from 'node:child_process';
import { existsSync, readdirSync } from 'node:fs';
import { readFile, writeFile } from 'node:fs/promises';
import { createServer } from 'node:http';
import { extname, join, normalize, sep } from 'node:path';
import { fileURLToPath } from 'node:url';
import { promisify } from 'node:util';

const run = promisify(execFile);
const here = fileURLToPath(new URL('.', import.meta.url));
const designs = join(here, '../designs');
const preview = join(here, '../.preview');
const picksFile = join(here, 'picks.json');
const port = Number(process.env.PORT ?? 4417);
const types = {
  '.html': 'text/html; charset=utf-8', '.css': 'text/css', '.js': 'text/javascript',
  '.json': 'application/json', '.svg': 'image/svg+xml', '.png': 'image/png',
  '.webp': 'image/webp', '.woff2': 'font/woff2',
};

await Promise.all(readdirSync(designs).filter((name) => /^[a-e]-/.test(name)).map(async (name) => {
  const id = name[0];
  if (existsSync(join(preview, id, 'index.html')) && !process.argv.includes('--build')) return;
  const cwd = join(designs, name);
  console.log(`Building design ${id.toUpperCase()}…`);
  if (!existsSync(join(cwd, 'node_modules'))) await run('npm', ['ci', '--no-audit', '--no-fund'], { cwd });
  await run('npx', ['astro', 'build', '--base', `/${id}`, '--outDir', `../../.preview/${id}`], { cwd });
}));

/** Designs refer to files in public/ from the root, so fall back to each design in turn. */
async function find(path) {
  const candidates = path === '/' ? [join(here, 'index.html')]
    : [preview, ...[...'abcde'].map((id) => join(preview, id))].map((root) => join(root, path.endsWith('/') ? `${path}index.html` : path));
  for (const file of candidates) {
    if (!file.startsWith(normalize(preview) + sep) && path !== '/') continue;
    try { return { file, body: await readFile(file) }; } catch { /* Try the next place. */ }
  }
}

createServer(async (request, response) => {
  try {
    const url = new URL(request.url, `http://localhost:${port}`);
    if (url.pathname === '/picks') {
      if (request.method === 'PUT') {
        // Only the picker page itself may write the file.
        if (request.headers.origin !== `http://${request.headers.host}`) return void response.writeHead(403).end();
        let text = '';
        for await (const chunk of request) text += chunk;
        await writeFile(picksFile, `${JSON.stringify(JSON.parse(text), null, 2)}\n`);
        return void response.writeHead(204).end();
      }
      const body = existsSync(picksFile) ? await readFile(picksFile) : '{}';
      return void response.writeHead(200, { 'content-type': types['.json'], 'cache-control': 'no-store' }).end(body);
    }
    const found = await find(decodeURIComponent(url.pathname));
    if (!found) return void response.writeHead(404).end('Not found');
    response.writeHead(200, { 'content-type': types[extname(found.file)] ?? 'application/octet-stream', 'cache-control': 'no-store' }).end(found.body);
  } catch {
    response.writeHead(400).end('Bad request');
  }
}).listen(port, '127.0.0.1', () => console.log(`Picker ready: http://localhost:${port}`));
