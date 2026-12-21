# Agent Instructions

## What to read

- Pick documents from `docs/INDEX.md` and read only what the task needs.
- Skip `docs/archive/` unless the task needs migration history or recovery steps for an old setup.
- Trust current source code over docs.

## Verification

- Run the relevant checks in `docs/commands.md` after making changes.

## Git

- Commit on local `main` after every change, one logical change per commit.
- `main` on GitHub is protected: never push it. Run `dot_local/bin/executable_dotfiles-pr` to open a PR that auto-merges once CI passes.
- Follow [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/), e.g. `feat(zsh): add alias`.

## Writing docs

- Write imperative, concise text with no preamble, and give a reason only where a mistake is likely.
- Put an explanation where the reader already is: a comment in the config file, script or workflow it explains. Reasons that span several files go in `docs/current/`, not in separate decision records.
- State current behavior only. History stays in git; move a finished migration record to `docs/archive/`.
- Keep one source of truth: link instead of duplicating.
- Update the affected docs in the same commit when behavior, commands or conventions change, and list every file in `docs/` in `docs/INDEX.md`.
