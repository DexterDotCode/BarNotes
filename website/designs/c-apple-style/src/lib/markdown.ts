/** The small Markdown subset BarNotes styles, shared by the build and the live note. */

export type Block = 'h1' | 'h2' | 'h3' | 'body' | 'bullet' | 'number' | 'task';

export interface Line {
  block: Block;
  indent: string;
  marker: string;
  content: string;
  checked: boolean;
}

export function parseLine(source: string): Line {
  const indent = /^ */.exec(source)![0];
  const rest = source.slice(indent.length);
  const make = (block: Block, marker: string, checked = false): Line => ({
    block,
    indent,
    marker,
    checked,
    content: rest.slice(marker.length),
  });

  const heading = /^(#{1,3}) /.exec(rest);
  if (heading) return make(`h${heading[1].length}` as Block, heading[0]);
  const task = /^- \[([ x])\] /.exec(rest);
  if (task) return make('task', task[0], task[1] === 'x');
  if (rest.startsWith('- ')) return make('bullet', '- ');
  const number = /^\d+\. /.exec(rest);
  if (number) return make('number', number[0]);
  return make('body', '');
}

const escape = (text: string) =>
  text.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');

function inline(text: string): string {
  const mark = (marker: string) => `<span class="md-mark">${marker}</span>`;
  return escape(text)
    .replace(
      /\*\*(?=\S)(.+?)\*\*/g,
      (_, inner) => `${mark('&#42;&#42;')}<b>${inner}</b>${mark('&#42;&#42;')}`,
    )
    .replace(/\*(?=\S)(.+?)\*/g, (_, inner) => `${mark('&#42;')}<i>${inner}</i>${mark('&#42;')}`);
}

export function renderLine(source: string): string {
  const { block, indent, marker, content, checked } = parseLine(source);
  const name = `ln ln-${block}${checked ? ' is-checked' : ''}`;
  if (source === '') return `<div class="${name}"><br></div>`;
  const markerHTML = marker ? `<span class="md-marker">${marker}</span>` : '';
  return `<div class="${name}">${indent}${markerHTML}<span class="md-text">${inline(content)}</span></div>`;
}

export const renderNote = (source: string) => source.split('\n').map(renderLine).join('');

/** The note without its Markdown markers. */
export const plainText = (source: string) =>
  source
    .split('\n')
    .map((line) => parseLine(line).content.replace(/\*+/g, ''))
    .join('\n');

export function summary(source: string) {
  const [title = '', ...rest] = plainText(source).split('\n').filter(Boolean);
  return { title, snippet: rest.join(' ') };
}

export function wordCount(source: string): string {
  const count = plainText(source).split(/\s+/).filter(Boolean).length;
  return `${count} ${count === 1 ? 'word' : 'words'}`;
}
