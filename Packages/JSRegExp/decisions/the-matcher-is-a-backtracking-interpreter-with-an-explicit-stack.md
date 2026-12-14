# The matcher is a backtracking interpreter with an explicit stack, not continuation closures

The specification's matchers are closures that call their continuation, which in Swift recurses once or more per character matched: a 100,000-character input overflows a thread's stack.
The tree is compiled to a list of instructions (character test, split, jump, group open and close, four loop steps that are RepeatMatcher, lookaround, backreference, assertion) and run with a program counter, a stack of choice points, and a trail of slot writes to undo on backtracking.
Recursion is only into lookaround bodies, as deep as the pattern nests them.
Rejected: closures (stack depth grows with input); a Pike VM or DFA (cannot do backreferences or the specification's priority order).
