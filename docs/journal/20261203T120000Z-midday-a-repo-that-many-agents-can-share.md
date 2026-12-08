# Midday: a repo that many agents can share

The organization and the repository were created, then a scaffold: one folder per package, repo-wide scripts that run each package's own scripts, a package generator, and CI that tests only what a change affects. The owner decided that agents may merge their own pull requests when CI is green, through a merge queue, with no human review per pull request. Several rules arrived as the owner noticed things: administrative files are always Markdown (`LICENSE.md`), agent instructions are `AGENT.md` rather than any one tool's file name, initialisms keep their capitalization (`HTTPParser`), changelogs are newest first.

The plan was turned into GitHub issues, milestones, labels, and a project board.
