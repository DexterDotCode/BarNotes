## Agent skills

### Issue tracker

Issues live in GitHub Issues on `DexterDotCode/BarNotes` (via the `gh` CLI). See `docs/agents/issue-tracker.md`.

### Triage labels

Default vocabulary: `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: one `GLOSSARY.md` and `docs/adr/` at the repo root. See `docs/agents/domain.md`. Product scope, shortcuts and project status are in `docs/product.md`.

## Conventions

- Write commit messages and PR descriptions with the `/git-commit` skill (Chris Beams' seven rules).
- Swift 6, SwiftUI plus AppKit glue. Tests use Swift Testing, not XCTest.
