export const links = {
  appStore: 'https://apps.apple.com/app/barnotes/id6744329261?mt=12',
  github: 'https://github.com/DexterDotCode/BarNotes',
  releases: 'https://github.com/DexterDotCode/BarNotes/releases',
  issues: 'https://github.com/DexterDotCode/BarNotes/issues',
  coffee: 'https://www.buymeacoffee.com/dextercode',
  maker: 'https://tanishmittal.dev',
};

/**
 * The page shows the version on `main`. Set `isShipped` to true once that version is in the
 * App Store, and every "not out yet" line goes away.
 */
export const release = { shown: '2.1', inAppStore: '1.1.1', isShipped: false };

/** For the Nav, its phone menu and the Footer. The design system allows six at most. */
export const sections = [
  { href: '#write', label: 'Writing' },
  { href: '#find', label: 'Search' },
  { href: '#papers', label: 'Papers' },
  { href: '#privacy', label: 'Privacy' },
  { href: '#keys', label: 'Shortcuts' },
  { href: '#questions', label: 'Questions' },
];

/** Same names and order as `ThemeColors.swift`. The colors live in `panel.css`. */
export const papers = ['Paper', 'Butter', 'Mint', 'Lilac', 'Peach', 'Sky', 'Rose', 'Lime', 'Translucent'];
/** The app's own default. */
export const defaultPaper = 'Sky';

/** Same names as `FontDesign.swift`. */
export const fonts = [
  { id: 'system', label: 'San Francisco' },
  { id: 'mono', label: 'SF Mono' },
  { id: 'rounded', label: 'SF Rounded' },
  { id: 'serif', label: 'New York' },
];

/** Made-up notes, oldest first, so the index gives the note number. The page opens on the last one. */
export const notes = [
  '# Lisbon\nThree nights, *one bag*\n- Tile museum, closed Monday\n- Tram 28 before nine\n- Ask Inês about the bakery',
  '# Bike\n- Chain is 11-speed\n- Tires 700 × 28, 80 psi\n- Serial number is under the crank',
  '# Books to borrow\n1. The Summer Book\n2. A Pattern Language\n3. Whatever Mira is reading',
  '# Lisbon money\n- [x] Flights\n- [x] Room by the river\n- [ ] Tram cards, *two*\n- [ ] Museum tickets\nKeep **€120** for food.',
  '# Landlord call\nBoiler visit on **Friday at nine**\n- Ask about the window\n- Get the invoice by email',
  '# Saturday\n- [x] Film from the lab\n- [ ] Oat milk, two lemons\n- [ ] Card for Mira\n## Dinner\n- Table for four at *eight*\n- Ask Sam about parking\n## Go on, try it\nThis note works. **Type anything.**',
];
export const deletedNotes = ['# Old gift ideas\n- Fountain pen\n- Climbing chalk'];
/** The note that goes with the trip budget in the pin section. */
export const pinnedNote = 3;

export interface Demo { name: string; text: string; start: string; type?: string; end: string }

/**
 * Each demo types `type` after `start`, one character at a time, through the same Markdown
 * code as the live note. A demo with no `type` changes `start` into `end` in one step.
 */
const bread = '# Focaccia\n';
export const demos: Demo[] = [
  { name: 'Headings', text: 'Type # and a space. Use two or three for smaller headings.', start: '', type: '# Focaccia\nFor Sunday lunch\n## Dough\n500 g bread flour\n### Oven\n220 °C for 22 minutes', end: '' },
  { name: 'Tasks', text: 'Type [] and a space. Click the box when the job is done.', start: bread, type: '- [ ] 500 g bread flour\n- [ ] 400 g warm water\n- [ ] 10 g salt\n- [ ] Olive oil, lots', end: '' },
  { name: 'Lists', text: 'Start with a dash or a number. Return adds the next item, and a second Return ends the list.', start: bread, type: '1. Mix, then leave it an hour\n2. Fold it four times\n3. Chill overnight\n- Dimples go in last', end: '' },
  { name: 'Bold and italic', text: 'Put two stars around bold and one around italic. ⌘B and ⌘I do the same.', start: bread, type: 'Bake at **220 °C** for 22 minutes.\nIt should look *almost* too dark.', end: '' },
  { name: 'Moving lines', text: 'Press ⌥↑ or ⌥↓ and the line moves. Numbers correct themselves.', start: bread + '1. Mix the dough\n2. Bake it\n3. Let it rise\n4. Olive oil on top', end: bread + '1. Mix the dough\n2. Let it rise\n3. Bake it\n4. Olive oil on top' },
];

/** A made-up note for the privacy section. */
export const secretNote = 'The cabin alarm is 7108, then the star. Spare key is under the blue pot.';

/** A made-up trip budget, the thing being worked on while the note is pinned. */
export const budget = [
  { item: 'Flights', plan: 180, spent: 164 },
  { item: 'Room by the river', plan: 270, spent: 270 },
  { item: 'Trams', plan: 20, spent: 0 },
  { item: 'Museums', plan: 30, spent: 0 },
  { item: 'Food', plan: 120, spent: 0 },
];

export const shortcuts = [
  { title: 'Notes', items: [
    ['⌘N', 'New note'], ['⌘[', 'Older note'], ['⌘]', 'Newer note'], ['⌘F', 'Search'], ['⌘D', 'Delete note'], ['⌘P', 'Pin'], ['Esc', 'Close'],
  ] },
  { title: 'Style', items: [
    ['⌘B', 'Bold'], ['⌘I', 'Italic'], ['⌘⌥1', 'Heading 1'], ['⌘⌥2', 'Heading 2'], ['⌘⌥3', 'Heading 3'], ['⌘⌥0', 'Body text'], ['⌘+', 'Larger text'],
  ] },
  { title: 'Lists and lines', items: [
    ['⌘⇧8', 'Bulleted list'], ['⌘⇧7', 'Numbered list'], ['⌘⇧9', 'Task list'], ['Tab', 'Indent item'], ['⌥↑', 'Move line up'], ['⌥↓', 'Move line down'], ['⌘↩', 'Open link'],
  ] },
];

/** The App Store tips, smallest first, with the names from the StoreKit configuration. */
export const tips = [
  { art: 'tipTreat', name: 'Tiny Treat' },
  { art: 'tipCookie', name: 'Chocolate Cookie' },
  { art: 'tipCupcake', name: 'Cupcake Boost' },
  { art: 'tipCake', name: 'Slice of Cake' },
  { art: 'tipPlatter', name: 'Dessert Platter' },
];

export const questions = [
  { q: 'What does it cost?', a: 'Nothing. BarNotes is free and open source, with no ads and no subscription.' },
  { q: 'Will it run on my Mac?', a: 'Yes, if your Mac has macOS 14 or later.' },
  { q: 'Do my notes sync?', a: 'No. Your notes stay on the Mac you wrote them on.' },
  { q: 'What happens when I delete a note?', a: 'It moves to Recently Deleted, inside search. You can bring it back for 30 days. After that it is gone for good.' },
  { q: 'What if another app uses ⌥⌘B?', a: 'Pick a different shortcut in Settings.' },
  { q: 'Can I get my text out again?', a: 'Yes. Copy a note as Markdown, or as plain text from the copy menu.' },
];
