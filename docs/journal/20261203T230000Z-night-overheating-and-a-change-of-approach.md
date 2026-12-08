# Night: overheating, and a change of approach

With eight agents compiling Swift and running test suites at once, the owner's laptop ran hot. Two causes: real work (eight builds and test runs on eight cores, the heaviest being test262 through the interpreter), and a repo-wide RuboCop run that was scanning every agent's copy of the repository. The RuboCop scan was fixed, the work was cut to four agents, then three, and the paused tasks were left with their work committed in their worktrees.

Two more lessons:

- **A permission prompt can get lost.** One agent waited about two hours on a permission prompt that had scrolled out of view in a busy orchestrating thread. Its finished work had already merged; it was stopped.
- **Driving a shared desktop is risky.** An agent checking the app sent one mouse click after a check showed another application in front, while the owner was using the machine. It may have landed in another window.

The owner decided that future parallel work runs as separate agent panels, one per task, rather than as background agents under one orchestrating thread, so that each task's prompts and output stay in its own place. These docs were written the same night, so that the state of the project can be read without scrolling through that thread.
