# A suspended generator keeps its registers in an environment cell

`generatorStart` and `yield` copy the frame's registers into a cell held in the generator's internal slots (kind `generator`, with the code, the position, and [[GeneratorState]] as numbers beside it, `GeneratorSlot` naming each) and leave the frame the way `return` does; `next`, `throw`, and `return` copy them back into a new frame on top of the register file and run it in a nested run loop.
The cell is traced like any environment, so a suspended generator keeps what its frame held alive.
A generator is resumed from Swift, so it counts toward `maximumNestedRuns`.
Rejected: keeping suspended frames on a side stack (a generator can outlive the call that made it and be resumed from anywhere), and a heap cell kind for generators (the cell and a few slot values are enough until profiles say otherwise).
