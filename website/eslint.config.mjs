// Oxlint does not check Astro markup yet, so ESLint runs Outtrue on .astro files only.
import parser from '@typescript-eslint/parser';
import * as astro from 'astro-eslint-parser';
import { defineConfig, globalIgnores } from 'eslint/config';
import outtrue from 'outtrue';

export default defineConfig(
  globalIgnores(['dist', '.astro', '.claude', 'designs', 'picker', '.preview']),
  {
    files: ['**/*.astro'],
    languageOptions: {
      parser: astro,
      parserOptions: { parser, extraFileExtensions: ['.astro'] },
    },
    plugins: { outtrue },

    rules: outtrue.configs.all.rules,
  },
);
