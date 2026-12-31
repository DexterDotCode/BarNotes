export const links = {
  appStore: 'https://apps.apple.com/app/barnotes/id6744329261?mt=12',
  github: 'https://github.com/DexterDotCode/BarNotes',
  releases: 'https://github.com/DexterDotCode/BarNotes/releases',
  issues: 'https://github.com/DexterDotCode/BarNotes/issues',
  maker: 'https://tanishmittal.dev',
};

/**
 * The page shows the version on `main`. Set `isShipped` to true once that version is in the
 * App Store, and every "not out yet" line goes away.
 */
export const release = { shown: '2.1', inAppStore: '1.1.1', isShipped: false };

/** Page sections, for the Nav, its phone menu and the Footer. */
export const sections = [
  { href: '#features', label: 'Features' },
  { href: '#look', label: 'Look' },
  { href: '#shortcuts', label: 'Shortcuts' },
  { href: '#privacy', label: 'Privacy' },
  { href: '#questions', label: 'Questions' },
];

/** Same names and order as `ThemeColors.swift`. The colors live in `NotePanel.astro`. */
export const papers = ['Paper', 'Butter', 'Mint', 'Lilac', 'Peach', 'Sky', 'Rose', 'Lime', 'Translucent'];
/** The app's own default. */
export const defaultPaper = 'Sky';

/** Same names as `FontDesign.swift`. */
export const fonts = ['San Francisco', 'SF Mono', 'SF Rounded', 'New York'];

export type Line =
  | { kind: 'h1' | 'h2' | 'h3' | 'plain' | 'bullet'; text: string }
  | { kind: 'task'; text: string; done?: boolean };

export interface Note {
  lines: Line[];
  position: string;
}

/** Made-up notes for the pictures of the app. */
export const heroNote: Note = {
  position: '7 / 7',
  lines: [
    { kind: 'h1', text: 'Saturday' },
    { kind: 'task', text: 'Water the plants', done: true },
    { kind: 'task', text: 'Pick up film from the lab', done: true },
    { kind: 'task', text: 'Oat milk, two lemons' },
    { kind: 'task', text: 'Card for Mira' },
    { kind: 'h2', text: 'Dinner' },
    { kind: 'bullet', text: 'Table for four at eight' },
    { kind: 'bullet', text: 'Ask Sam about parking' },
    { kind: 'plain', text: 'Bring the good olives.' },
  ],
};

export const recipeNote: Note = {
  position: '3 / 7',
  lines: [
    { kind: 'h1', text: 'Focaccia' },
    { kind: 'task', text: '500 g bread flour', done: true },
    { kind: 'task', text: '400 g warm water', done: true },
    { kind: 'task', text: '10 g salt' },
    { kind: 'task', text: '5 g instant yeast' },
    { kind: 'h3', text: 'Oven' },
    { kind: 'plain', text: '220 °C for 22 minutes' },
  ],
};

export const foundNotes = [
  { title: 'Saturday', snippet: 'Water the plants Pick up film from the lab' },
  { title: 'Standup', snippet: 'Fix the footer overlap Reply to Sam' },
  { title: 'Focaccia', snippet: '500 g bread flour 400 g warm water' },
  { title: 'Lisbon', snippet: 'Three nights, one bag Tram 28 before nine' },
  { title: 'Books to borrow', snippet: 'The Summer Book A Pattern Language' },
];

export const shortcuts = [
  { keys: '⌥⌘B', title: 'Open or close BarNotes', text: 'Works from any app. You can change it in Settings.' },
  { keys: '⌘N', title: 'Start a new note', text: 'Leave it blank and BarNotes throws it away for you.' },
  { keys: '⌘[ ⌘]', title: 'Move between notes', text: 'Back to an older one, forward to a newer one.' },
  { keys: '⌘F', title: 'Search every note', text: 'Arrow keys to choose, Return to open.' },
  { keys: '⌘P', title: 'Pin the window', text: 'It floats in front while you work in another app.' },
  { keys: '⌘D', title: 'Delete a note', text: 'It waits in Recently Deleted for 30 days.' },
];

export const questions = [
  { q: 'What does it cost?', a: 'Nothing. BarNotes is free. If it earns a spot in your menu bar, there is a Tip Jar in Settings.' },
  { q: 'Will it run on my Mac?', a: 'Yes, if your Mac has macOS 14 or later.' },
  { q: 'Do my notes sync?', a: 'No. They stay on the Mac you wrote them on.' },
  { q: 'What happens when I delete a note?', a: 'It moves to Recently Deleted, inside search. You can restore it for 30 days, then it is gone for good.' },
];
