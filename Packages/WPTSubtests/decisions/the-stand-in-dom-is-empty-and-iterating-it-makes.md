# The stand-in DOM is empty, and iterating it makes the count a lower bound

Elements would need the real parser and DOM; tests that build subtests from their own markup are the minority.
Reading `length`, `forEach`, or an iterator of the stand-in outside a subtest's body marks the count, so a caller can tell a total from a floor.
So does a script not in the suite folder, a top-level exception, and a promise test still waiting at the end.
