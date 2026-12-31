# BarNotes website

The landing page for BarNotes, built with Astro.

```
npm install
npm run dev
```

Run `npm run lint`, `npm run format:check` and `npm run build` before you commit.

When version 2.1 reaches the App Store, set `isShipped` to true in
`src/data/site.ts` and the "not released yet" lines go away.

## Where the page came from

The page combines parts of five designs. `picker/picks.json` records the choice
for each part. The designs are in `designs/`, and `node website/picker/serve.mjs`
from the repo root shows them side by side at <http://localhost:4417>. Nothing in
the final page depends on `designs/` or `picker/`.
