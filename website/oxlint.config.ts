import { defineConfig, type OxlintConfig } from 'oxlint';
import { withBaseline } from 'outtrue';
import all from 'outtrue/configs/all.json' with { type: 'json' };
import baseline from './lint/outtrue-baseline.json' with { type: 'json' };

// ESLint runs Outtrue on .astro files (see eslint.config.mjs), so it is off for them here.
const outtrueOff = Object.fromEntries(Object.keys(all.rules).map((rule) => [rule, 'off' as const]));

export default defineConfig(
  withBaseline(
    {
      extends: [all as unknown as OxlintConfig],
      plugins: ['typescript', 'unicorn', 'oxc'],
      categories: { correctness: 'error' },
      // Existing code breaks these rules. Set each one to 'error' once it is fixed.
      rules: {
        'typescript/no-meaningless-void-operator': 'warn',
      },
      options: { typeAware: true },

      ignorePatterns: ['dist', '.astro', '.claude', 'designs', 'picker', '.preview'],
      overrides: [{ files: ['**/*.astro'], rules: outtrueOff }],
    },
    baseline,
  ),
);
