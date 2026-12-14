# Unwritten states were one explicit `unimplemented` state

While the tokenizer was being built up over several PRs, a transition into a group of states that did not exist yet went to `State.unimplemented`, which discarded the rest of the input.
Rejected: landing the whole state machine in one PR (too big to review), and treating unwritten markup as text (wrong output that looks plausible).
The affected tests sat in the expected-failure lists, and the state was deleted when the last group landed.
