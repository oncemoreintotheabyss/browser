# Changelog

Repo-wide changes only: scripts, CI, templates, tooling.
Each package keeps its own `CHANGELOG.md`.

## Unreleased

- Repo scaffold: README, AGENT.md, license, changelog.
- Repo-wide scripts that run the matching script in every package.
- `script/new-package` and the package template it generates from.
- CI that tests only the packages a change affects, plus their dependents.
- `STYLE.md`, the code style guide, starting with how initialisms are capitalized.
- Gemfile with RuboCop to lint the Brewfile, Gemfile, and Ruby scripts; runs in `script/lint` and CI.
