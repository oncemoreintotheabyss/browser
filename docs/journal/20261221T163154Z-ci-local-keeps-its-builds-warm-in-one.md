# ci-local keeps its builds warm in one checkout per slot

Every task gets a fresh worktree, so its first build of a package, and everything that package depends on, starts from an empty `.build` (issue 2006).
`script/ci-local` used to test in that same worktree, so every run built cold.

Measured on the laptop, one package's `script/cibuild` from a fresh worktree, then again in the same worktree:

| Package    | Cold | Warm |
|------------|-----:|-----:|
| Infra      |   8s |   2s |
| DOM        |  13s |   3s |
| URLPattern |  44s |  10s |

A `ConformanceRunner` change affects 43 packages and the Browser app; its first `ci-local` run in a new slot checkout took 2,672 seconds.

The choice is the one issue 2008 already made: `ci-local` tests in a persistent checkout per slot, `<git-common-dir>/ci-local-<slot>`, which only the run holding that slot touches.
Each package's `.build` there survives from one run to the next, so after the first run a slot rebuilds only what the merged change touched.
Two runs never share a `.build`, because two runs never hold the same slot.

Rejected:

- One long-lived worktree per work stream that switches branches: it bends one task, one worktree, and a branch switch can leave files from the last task behind.
- A scratch path shared between task worktrees: SwiftPM's build records name the sources by absolute path, so a worktree at another path does not reuse them, and two agents building at once would share one `.build`.
- SwiftPM's shared cache (`--cache-path`): it holds fetched package repositories, not build products, and the repo has almost no remote dependencies.

A task worktree's own `script/cibuild` stays cold the first time; for one package that is under a minute.
