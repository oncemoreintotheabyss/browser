# Each agent keeps one worktree

Until now every task got a fresh worktree at `../worktrees/<issue>`, so its first build started from an empty `.build`.
SwiftPM's build records name the sources by absolute path, so a worktree at a new path reuses nothing from the last one.
Measured on the laptop, one package's `script/cibuild` took 8 seconds cold and 2 warm for Infra, and 44 cold and 10 warm for URLPattern; packages that depend on JavaScriptCoreEngine cost far more.

Issue 2008 kept one task per worktree and rejected one long-lived worktree per work stream that switches branches, because a switch can leave the last task's files behind.
We now take that path, and guard the switch instead: each agent keeps one worktree at a fixed path, `../worktrees/agent-<n>`, and starts each task by checking that `git status` is clean and `git clean -n` lists nothing, then `gh issue develop <number> --base main --checkout`.

Isolation is unchanged where it matters: no two agents share a checkout or a `.build`.
`script/ci-local` already tests in a checkout per slot, so an agent no longer waits for its pull request to merge before starting the next task; every branch still starts from `main`, so nothing is stacked.

It goes with running only the tests being changed while going red and green (issue 2859): together, a step is an incremental build of one package and one filtered suite.
