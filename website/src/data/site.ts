export const links = {
  appStore: 'https://apps.apple.com/app/barnotes/id6744329261?mt=12',
  github: 'https://github.com/DexterDotCode/BarNotes',
  directDownload: 'https://github.com/DexterDotCode/BarNotes/releases/tag/v1.1',
  issues: 'https://github.com/DexterDotCode/BarNotes/issues',
  coffee: 'https://www.buymeacoffee.com/dextercode',
};

/**
 * The page shows the version on `main`. Set `isShipped` to true once that version is in the
 * App Store, and every "not released yet" line goes away.
 */
export const release = { shown: '2.1', inAppStore: '1.1.1', onGitHub: '1.1', isShipped: false };

/** Same names and order as `ThemeColors.swift`. The values live in `global.css`. */
export const papers = [
  { id: 'paper', label: 'Paper' },
  { id: 'butter', label: 'Butter' },
  { id: 'mint', label: 'Mint' },
  { id: 'lilac', label: 'Lilac' },
  { id: 'peach', label: 'Peach' },
  { id: 'sky', label: 'Sky' },
  { id: 'rose', label: 'Rose' },
  { id: 'lime', label: 'Lime' },
  { id: 'translucent', label: 'Translucent' },
];
/** The app's own default. */
export const defaultPaper = 'sky';

/** Same names as `FontDesign.swift`. */
export const faces = [
  { id: 'system', label: 'San Francisco' },
  { id: 'mono', label: 'SF Mono' },
  { id: 'rounded', label: 'SF Rounded' },
  { id: 'serif', label: 'New York' },
];

/** The note the page opens on. Its first line is the headline. */
export const openingNote =
  '# Tiny notes, right in your menu bar.\nPick up *before six*:\n- [x] Film from the lab\n- [ ] Oat milk, two lemons\n- [ ] Card for Mira\n### Try it\nThis note works. **Type anything.**';

export const ovenNote =
  '# Focaccia\n- [x] 500 g bread flour\n- [x] 400 g warm water\n- [ ] 10 g salt\n- [ ] 5 g instant yeast\n- [ ] Olive oil\n### Oven\n**220 °C**, 22 minutes';

/** Sample notes for search, oldest first, so the index matches the note number. */
export const sampleNotes = [
  '# Lisbon\n*Three nights, one bag*\n- Tile museum, closed Monday\n- Tram 28 before nine\n- Ask Inês about the bakery',
  '# Bike\n- Chain: 11-speed\n- Tyres 700 × 28, 80 psi\n- Serial number is under the crank',
  '# Standup\n- [x] Fix the footer overlap\n- [ ] Reply to Sam about the invoice\n- [ ] Book the room for Friday',
  '# Books to borrow\n1. The Summer Book\n2. A Pattern Language\n3. Whatever Mira is reading',
  '# Landlord call\nBoiler visit on **Friday at nine**\n- Ask about the window\n- Get the invoice by email',
];
export const deletedNotes = ['# Old gift ideas\n- Fountain pen\n- Climbing chalk'];

/** Each sample carries the same words, so only the style changes. */
export const marks = [
  { type: '[] ', name: 'Task', source: '- [ ] Water the plants', before: '', after: 'Water the plants' },
  { type: '# ', name: 'Heading', source: '# Water the plants', before: '', after: 'Water the plants' },
  { type: '- ', name: 'Bulleted list', source: '- Water the plants', before: '', after: 'Water the plants' },
  { type: '1. ', name: 'Numbered list', source: '1. Water the plants', before: '', after: 'Water the plants' },
  { type: '**', name: 'Bold', source: 'Water **the plants**', before: 'Water ', after: 'the plants**' },
  { type: '*', name: 'Italic', source: 'Water *the plants*', before: 'Water ', after: 'the plants*' },
];

/** `codes` name the keys to light on the drawn keyboard. */
export const shortcuts = [
  { title: 'Notes', items: [
    { keys: '⌥⌘B', codes: 'opt cmd b', label: 'Open or close BarNotes' },
    { keys: '⌘N', codes: 'cmd n', label: 'New note' },
    { keys: '⌘[', codes: 'cmd [', label: 'Older note' },
    { keys: '⌘]', codes: 'cmd ]', label: 'Newer note' },
    { keys: '⌘F', codes: 'cmd f', label: 'Search' },
    { keys: '⌘D', codes: 'cmd d', label: 'Delete note' },
    { keys: '⌘P', codes: 'cmd p', label: 'Pin' },
    { keys: 'Esc', codes: 'esc', label: 'Close' },
  ] },
  { title: 'Style', items: [
    { keys: '⌘B', codes: 'cmd b', label: 'Bold' },
    { keys: '⌘I', codes: 'cmd i', label: 'Italic' },
    { keys: '⌘⌥1–3', codes: 'cmd opt 1 2 3', label: 'Heading 1, 2 or 3' },
    { keys: '⌘⌥0', codes: 'cmd opt 0', label: 'Body text' },
    { keys: '⌘+', codes: 'cmd =', label: 'Larger text' },
    { keys: '⌘−', codes: 'cmd -', label: 'Smaller text' },
  ] },
  { title: 'Lists and lines', items: [
    { keys: '⌘⇧8', codes: 'cmd shift 8', label: 'Bulleted list' },
    { keys: '⌘⇧7', codes: 'cmd shift 7', label: 'Numbered list' },
    { keys: '⌘⇧9', codes: 'cmd shift 9', label: 'Task list' },
    { keys: 'Tab', codes: 'tab', label: 'Indent list item' },
    { keys: '⌥↑', codes: 'opt up', label: 'Move line up' },
    { keys: '⌥↓', codes: 'opt down', label: 'Move line down' },
    { keys: '⌘↩', codes: 'cmd return', label: 'Open link' },
  ] },
];
