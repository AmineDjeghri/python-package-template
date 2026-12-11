# Agent instructions

Shared repository rules for Codex and Claude Code.

## What this repo is

A template for a Python package (library), managed with uv: `src/python_package_template/`
(pydantic-settings + loguru in `settings.py`), tests, a documentation site (properdocs / MkDocs
Material) and semantic-release. A release is a GitHub release (wheel + sdist) plus the
documentation on GitHub Pages; there is no package index. Developer docs: `docs/developer/`.

## Commands

```bash
just install-dev          # .venv with dev and docs tools, plus the git hooks in a checkout
just pre-commit-install   # reinstall the git hooks if needed
just test-all                 # required comprehensive software validation
just pre-commit           # static hooks; just test-all remains required
just run                  # run the example
just build-package        # dist/ wheel + sdist
just deploy-doc-local     # build and serve the documentation
just release-status       # read-only preflight: branch, tree, origin sync, tag, GitHub release state
just release-version      # build packages, semantic-release: version, CHANGELOG, tag, GitHub release (main/dev, clean, in sync)
just release-assets       # attach dist/ to the GitHub release
just release              # release-version + verified release-assets (manual release)
just deploy-doc-gh        # documentation to GitHub Pages
```

## Rules

- Use the `just` targets; workflows call `just`, never re-implement a step. A manual release and
  a GitHub Actions release run the same targets (`justfiles/release.just` and `scripts/release.sh`).
- Recipes live in `justfiles/<group>.just`, one file per `[group]`; `justfile` holds the settings,
  variables and imports.
- Never commit, push, tag, create a GitHub release, run `just release*` / `just deploy-doc-gh` or
  `gh workflow run` without asking first.
- `just release-version` must keep its guards: branch `main` or `dev`, clean tree, in sync with
  `origin`, token from `GH_TOKEN`, then the saved `gh auth token`, then a prompt. Never print a credential.
- Versions, tags and `CHANGELOG.md` belong to semantic-release (Conventional Commits,
  `docs/developer/3.conventions.md`): never edit `project.version` by hand.
- Settings in `ApplicationSettings`; secrets as `SecretStr`, set by environment or `.env`, never in
  a file of the repository. A new or renamed environment variable also goes in `.env.example` and,
  if CI needs it, in the workflow `env:`.
- Logging with the package's loguru logger (`from python_package_template.settings import logger`).
- Tests run in parallel (pytest-xdist): no shared state between tests.
- Docs: numbered pages in `docs/developer/`, one purpose line, numbered steps, short tables, no
  long prose. Keep `properdocs.yml` nav and the README table in step.

## Required software validation

`just test-all` is the required comprehensive software check for users, developers and CI.
`just test-local` is only a focused diagnostic command. A local-only pass, integration collection,
or skipped/unavailable integration does not establish full validation. Keep coverage and artifact/runtime
checks explicit alongside software validation. Never execute live authentication/integration without
the user's authorization; if it was not authorized or services are unavailable, report full validation
as incomplete instead of claiming the change fully verified.

## Agent files and skills

`AGENTS.md` is canonical; `CLAUDE.md` is a relative symlink to it. Edit this file directly.
For native Windows checkouts, enable Git symlinks (`core.symlinks=true`).
If repo-specific skills are added, keep their source in `.claude/skills/<name>/SKILL.md` and
expose each one to Codex with `.agents/skills/<name>` pointing to `../../.claude/skills/<name>`.
Do not copy shared or bundled skills into this repository.
