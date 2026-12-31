export const links = {
  appStore: 'https://apps.apple.com/app/barnotes/id6744329261?mt=12',
  github: 'https://github.com/DexterDotCode/BarNotes',
  directDownload: 'https://github.com/DexterDotCode/BarNotes/releases/tag/v1.1',
  issues: 'https://github.com/DexterDotCode/BarNotes/issues',
  coffee: 'https://www.buymeacoffee.com/dextercode',
  composeNotes: 'https://apps.apple.com/app/compose-notes/id6743021076',
};

/**
 * The page describes the version on `main`. Set `isShipped` to true once that version is
 * in the App Store, and the "not released yet" lines go away.
 */
export const release = {
  shown: '2.1',
  inAppStore: '1.1.1',
  onGitHub: '1.1',
  isShipped: false,
};

/** Same names and order as `ThemeColors.swift`. The values live in `tokens.css`. */
export const noteColours = [
  { id: 'paper', label: 'Paper' },
  { id: 'butter', label: 'Butter' },
  { id: 'mint', label: 'Mint' },
  { id: 'lilac', label: 'Lilac' },
  { id: 'peach', label: 'Peach' },
  { id: 'sky', label: 'Sky' },
  { id: 'rose', label: 'Rose' },
  { id: 'lime', label: 'Lime' },
  { id: 'translucent', label: 'Translucent' },
] as const;

export const defaultColour = 'butter';

/** Same names as `FontDesign.swift`. */
export const noteFonts = [
  { id: 'system', label: 'San Francisco' },
  { id: 'mono', label: 'SF Mono' },
  { id: 'rounded', label: 'SF Rounded' },
  { id: 'serif', label: 'New York' },
] as const;

/** Sample notes, oldest first, so the index matches the note number in the footer. */
export const notes = [
  '# Lisbon\n*Three nights, one bag*\n- Tile museum, closed Monday\n- Tram 28 before nine\n- Ask Inês about the bakery',
  '# Bread\n1. 500 g flour, 350 g water\n2. Rest for an hour\n3. 10 g salt, then fold\n### Oven\n240 °C with the lid on',
  '# Standup\n- [x] Fix the footer overlap\n- [ ] Reply to Sam about the invoice\n- [ ] Book the room for Friday',
  '# Tuesday\nPick up *before six*:\n- [x] Film from the lab\n- [ ] Oat milk, two lemons\n- [ ] Card for Mira\n### Try it\nThis note works. **Type anything.**',
];

export const jottings = [
  'the door code.',
  'what Sam just said.',
  'oat milk, two lemons.',
  'a line for the speech.',
  'tram 28, before nine.',
  'the idea from lunch.',
];

export const deletedNotes = ['# Old gift ideas\n- Fountain pen\n- Climbing chalk'];

export const shortcutGroups = [
  {
    title: 'Notes',
    items: [
      { keys: ['⌥', '⌘', 'B'], label: 'Open or close BarNotes' },
      { keys: ['⌘', 'N'], label: 'New note' },
      { keys: ['⌘', '['], label: 'Older note' },
      { keys: ['⌘', ']'], label: 'Newer note' },
      { keys: ['⌘', 'F'], label: 'Search notes' },
      { keys: ['⌘', 'D'], label: 'Delete note' },
      { keys: ['⌘', 'P'], label: 'Pin' },
      { keys: ['Esc'], label: 'Close' },
    ],
  },
  {
    title: 'Style',
    items: [
      { keys: ['⌘', 'B'], label: 'Bold' },
      { keys: ['⌘', 'I'], label: 'Italic' },
      { keys: ['⌘', '⌥', '1–3'], label: 'Heading 1, 2 or 3' },
      { keys: ['⌘', '⌥', '0'], label: 'Body text' },
      { keys: ['⌘', '+'], label: 'Larger text' },
      { keys: ['⌘', '−'], label: 'Smaller text' },
    ],
  },
  {
    title: 'Lists and lines',
    items: [
      { keys: ['⌘', '⇧', '8'], label: 'Bulleted list' },
      { keys: ['⌘', '⇧', '7'], label: 'Numbered list' },
      { keys: ['⌘', '⇧', '9'], label: 'Task list' },
      { keys: ['Tab'], label: 'Indent list item' },
      { keys: ['⌥', '↑'], label: 'Move line up' },
      { keys: ['⌥', '↓'], label: 'Move line down' },
      { keys: ['⌘', '↩'], label: 'Open link' },
    ],
  },
];

const keyNames: Record<string, string> = {
  '⌥': 'Option',
  '⌘': 'Command',
  '⇧': 'Shift',
  '[': 'Left Bracket',
  ']': 'Right Bracket',
  '1–3': '1, 2 or 3',
  '+': 'Plus',
  '−': 'Minus',
  '↑': 'Up Arrow',
  '↓': 'Down Arrow',
  '↩': 'Return',
  Esc: 'Escape',
};
export const spokenKeys = (keys: readonly string[]) =>
  keys.map((key) => keyNames[key] ?? key).join(' ');
