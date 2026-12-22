# Agent Instructions

## What to read

- Pick documents from `docs/INDEX.md` and read only what the task needs.
- Trust current source code over docs.

## Verification

- Run the relevant checks in `docs/commands.md` after making changes.

## Git

- Never commit to `main`. Start each change on a branch from the latest main: `git fetch origin main && git switch -c <type>/<kebab-case-summary> origin/main`, using a Conventional Commits type.
- Commit after every change, one logical change per commit.
- Push and open a PR only when the user asks. Then run `dot_local/bin/executable_dotfiles-pr`, which pushes the branch and opens a PR that auto-merges once CI passes. Never push `main`.
- Switch back to `main` after opening the PR: chezmoi's autoCommit and `chezmoi update` use the checked-out branch. Fixes for that PR's CI failures go on the same branch; start a new branch for unrelated work.
- After the PR merges, run `git delete-branch`: it switches to `main`, pulls, and deletes every local branch whose remote branch GitHub deleted.
- Follow [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/), e.g. `feat(zsh): add alias`.

## Writing docs

- Write imperative, concise text with no preamble, and give a reason only where a mistake is likely.
- Put an explanation where the reader already is: a comment in the config file, script or workflow it explains. Reasons that span several files go in `docs/`, not in separate decision records.
- State current behavior only. History, including finished migrations, stays in git.
- Keep one source of truth: link instead of duplicating.
- Update the affected docs in the same commit when behavior, commands or conventions change, and list every file in `docs/` in `docs/INDEX.md`.
